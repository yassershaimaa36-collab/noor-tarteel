import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../models/quran_models.dart';

/// Manages verse-by-verse Quran audio playback with speed control,
/// repeat-N-times memorization loop, and progressive offline MP3 caching
/// per Surah or per Juz without bloating the base APK.
class QuranAudioService {
  final AudioPlayer _player = AudioPlayer();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  bool _playing = false;
  int _currentSurah = 0;
  int _currentAyah = 0;
  int _currentRepeatIteration = 0;
  int _targetRepeats = 1;
  bool _stopRequested = false;
  bool _cancelDownloadRequested = false;
  CancelToken? _activeCancelToken;

  VoidCallback? onStateChanged;

  bool get isPlaying => _playing;
  int get currentSurah => _currentSurah;
  int get currentAyah => _currentAyah;
  int get currentRepeatIteration => _currentRepeatIteration;
  int get targetRepeats => _targetRepeats;

  void cancelDownload() {
    _cancelDownloadRequested = true;
    _activeCancelToken?.cancel('user_cancelled');
    _activeCancelToken = null;
  }

  Future<Directory> _reciterRoot(String reciterId) async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}/quran_audio/$reciterId');
  }

  Future<Directory> _cacheDirForSurah(String reciterId, int surahNumber) async {
    final root = await _reciterRoot(reciterId);
    final dir = Directory('${root.path}/$surahNumber');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _localFile(
    String reciterId,
    int surahNumber,
    int ayahNumber,
  ) async {
    final dir = await _cacheDirForSurah(reciterId, surahNumber);
    final name = ayahNumber.toString().padLeft(3, '0');
    return File('${dir.path}/$name.mp3');
  }

  /// Fast scan returning cached ayah counts and total bytes per Surah for [reciterId].
  Future<({Map<int, int> countsBySurah, Map<int, int> bytesBySurah, int totalBytes})>
      scanCacheForReciter(String reciterId) async {
    final counts = <int, int>{};
    final bytes = <int, int>{};
    var totalAll = 0;

    try {
      final docs = await getApplicationDocumentsDirectory();
      final audioRoot = Directory('${docs.path}/quran_audio');
      if (!await audioRoot.exists()) {
        return (
          countsBySurah: counts,
          bytesBySurah: bytes,
          totalBytes: 0,
        );
      }

      // Compute total bytes across all reciters
      await for (final entity in audioRoot.list(recursive: true)) {
        if (entity is File) {
          totalAll += await entity.length();
        }
      }

      // Per-surah details for active reciter
      final reciterDir = Directory('${audioRoot.path}/$reciterId');
      if (await reciterDir.exists()) {
        await for (final sub in reciterDir.list()) {
          if (sub is Directory) {
            final surahNum = int.tryParse(sub.uri.pathSegments.lastWhere(
              (s) => s.isNotEmpty,
              orElse: () => '',
            ));
            if (surahNum == null) continue;
            var fileCount = 0;
            var surahBytes = 0;
            await for (final f in sub.list()) {
              if (f is File && f.path.endsWith('.mp3')) {
                final len = await f.length();
                if (len >= 1024) {
                  fileCount++;
                  surahBytes += len;
                }
              }
            }
            if (fileCount > 0) {
              counts[surahNum] = fileCount;
              bytes[surahNum] = surahBytes;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Scan cache error: $e');
    }

    return (countsBySurah: counts, bytesBySurah: bytes, totalBytes: totalAll);
  }

  Future<bool> isSurahDownloaded(ReciterInfo reciter, SurahModel surah) async {
    try {
      final root = await _reciterRoot(reciter.id);
      final dir = Directory('${root.path}/${surah.number}');
      if (!await dir.exists()) return false;
      var valid = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          if (await entity.length() >= 1024) valid++;
        }
      }
      return valid >= surah.numberOfAyahs;
    } catch (_) {
      return false;
    }
  }

  Future<int> totalCacheBytes() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final root = Directory('${docs.path}/quran_audio');
      if (!await root.exists()) return 0;
      var total = 0;
      await for (final entity in root.list(recursive: true)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<void> deleteSurahCache(String reciterId, int surahNumber) async {
    try {
      final root = await _reciterRoot(reciterId);
      final dir = Directory('${root.path}/$surahNumber');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Delete surah cache error: $e');
    }
  }

  Future<void> deleteJuzCache(
    String reciterId,
    List<AyahRef> juzAyahs,
  ) async {
    try {
      final root = await _reciterRoot(reciterId);
      for (final ref in juzAyahs) {
        final name = ref.ayah.number.toString().padLeft(3, '0');
        final f = File('${root.path}/${ref.surah.number}/$name.mp3');
        if (await f.exists()) {
          await f.delete();
        }
      }
    } catch (e) {
      debugPrint('Delete juz cache error: $e');
    }
  }

  Future<void> clearAllCache() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final root = Directory('${docs.path}/quran_audio');
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Clear cache error: $e');
    }
  }

  /// Downloads every ayah MP3 of a Surah for offline use with cancellation support.
  Future<bool> downloadSurah({
    required ReciterInfo reciter,
    required SurahModel surah,
    void Function(double progress)? onProgress,
  }) async {
    _cancelDownloadRequested = false;
    final token = CancelToken();
    _activeCancelToken = token;
    try {
      final total = surah.ayahs.length;
      for (var i = 0; i < total; i++) {
        if (_cancelDownloadRequested) return false;
        final ayah = surah.ayahs[i];
        final file = await _localFile(reciter.id, surah.number, ayah.number);
        if (!await file.exists() || await file.length() < 1024) {
          final url = reciter.ayahUrl(surah.number, ayah.number);
          await _dio.download(url, file.path, cancelToken: token);
        }
        onProgress?.call((i + 1) / total);
      }
      return true;
    } catch (e) {
      debugPrint('Download surah error: $e');
      return false;
    } finally {
      if (identical(_activeCancelToken, token)) {
        _activeCancelToken = null;
      }
    }
  }

  /// Progressively downloads all ayahs belonging to a specific Juz (1..30).
  Future<bool> downloadJuz({
    required ReciterInfo reciter,
    required List<AyahRef> juzAyahs,
    void Function(double progress, int completed, int total)? onProgress,
  }) async {
    if (juzAyahs.isEmpty) return false;
    _cancelDownloadRequested = false;
    final token = CancelToken();
    _activeCancelToken = token;
    try {
      final total = juzAyahs.length;
      for (var i = 0; i < total; i++) {
        if (_cancelDownloadRequested) return false;
        final ref = juzAyahs[i];
        final file =
            await _localFile(reciter.id, ref.surah.number, ref.ayah.number);
        if (!await file.exists() || await file.length() < 1024) {
          final url = reciter.ayahUrl(ref.surah.number, ref.ayah.number);
          await _dio.download(url, file.path, cancelToken: token);
        }
        onProgress?.call((i + 1) / total, i + 1, total);
      }
      return true;
    } catch (e) {
      debugPrint('Download juz error: $e');
      return false;
    } finally {
      if (identical(_activeCancelToken, token)) {
        _activeCancelToken = null;
      }
    }
  }

  /// Plays a single ayah [repeatCount] times at [speed] (0.75, 1.0, 1.25).
  /// Uses offline cached file automatically when available.
  Future<void> playAyah({
    required ReciterInfo reciter,
    required int surahNumber,
    required int ayahNumber,
    required double speed,
    required int repeatCount,
    VoidCallback? onAllRepeatsFinished,
    void Function(String error)? onError,
  }) async {
    await stop();
    _stopRequested = false;
    _playing = true;
    _currentSurah = surahNumber;
    _currentAyah = ayahNumber;
    _targetRepeats = repeatCount;
    _currentRepeatIteration = 0;
    onStateChanged?.call();

    try {
      final local = await _localFile(reciter.id, surahNumber, ayahNumber);
      final hasLocal = await local.exists() && await local.length() > 1024;
      final url = reciter.ayahUrl(surahNumber, ayahNumber);

      for (var i = 1; i <= repeatCount; i++) {
        if (_stopRequested) break;
        _currentRepeatIteration = i;
        onStateChanged?.call();

        if (hasLocal) {
          await _player.setFilePath(local.path);
        } else {
          await _player.setUrl(url);
        }
        await _player.setSpeed(speed);
        await _player.play();

        if (i < repeatCount && !_stopRequested) {
          await Future.delayed(const Duration(milliseconds: 550));
        }
      }

      if (!_stopRequested) {
        onAllRepeatsFinished?.call();
      }
    } catch (e) {
      debugPrint('Audio playback error: $e');
      onError?.call(
        'تعذر تشغيل الصوت. تحقق من الإنترنت أو حمّل السورة/الجزء للاستماع بدون إنترنت.',
      );
    } finally {
      _playing = false;
      _currentRepeatIteration = 0;
      onStateChanged?.call();
    }
  }

  Future<void> setSpeed(double speed) async {
    try {
      await _player.setSpeed(speed);
    } catch (_) {}
  }

  Future<void> stop() async {
    _stopRequested = true;
    _playing = false;
    _currentRepeatIteration = 0;
    try {
      await _player.stop();
    } catch (_) {}
    onStateChanged?.call();
  }

  void dispose() {
    cancelDownload();
    _stopRequested = true;
    _player.dispose();
  }
}
