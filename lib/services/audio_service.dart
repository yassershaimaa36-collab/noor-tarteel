import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../models/quran_models.dart';

/// Manages verse-by-verse Quran audio playback with speed control,
/// repeat-N-times memorization loop, and offline MP3 caching.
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

  VoidCallback? onStateChanged;

  bool get isPlaying => _playing;
  int get currentSurah => _currentSurah;
  int get currentAyah => _currentAyah;
  int get currentRepeatIteration => _currentRepeatIteration;
  int get targetRepeats => _targetRepeats;

  Future<Directory> _cacheDirForSurah(String reciterId, int surahNumber) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/quran_audio/$reciterId/$surahNumber');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _localFile(String reciterId, int surahNumber, int ayahNumber) async {
    final dir = await _cacheDirForSurah(reciterId, surahNumber);
    final name = ayahNumber.toString().padLeft(3, '0');
    return File('${dir.path}/$name.mp3');
  }

  /// Checks whether all ayahs of a surah are downloaded for offline playback.
  Future<bool> isSurahDownloaded(ReciterInfo reciter, SurahModel surah) async {
    try {
      final dir = await _cacheDirForSurah(reciter.id, surah.number);
      for (final ayah in surah.ayahs) {
        final name = ayah.number.toString().padLeft(3, '0');
        final f = File('${dir.path}/$name.mp3');
        if (!await f.exists() || await f.length() < 1024) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Returns total cached audio size in bytes.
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

  /// Downloads every ayah MP3 of a Surah for offline use.
  Future<bool> downloadSurah({
    required ReciterInfo reciter,
    required SurahModel surah,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final total = surah.ayahs.length;
      for (var i = 0; i < total; i++) {
        final ayah = surah.ayahs[i];
        final file = await _localFile(reciter.id, surah.number, ayah.number);
        if (!await file.exists() || await file.length() < 1024) {
          final url = reciter.ayahUrl(surah.number, ayah.number);
          await _dio.download(url, file.path);
        }
        onProgress?.call((i + 1) / total);
      }
      return true;
    } catch (e) {
      debugPrint('Download surah error: $e');
      return false;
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
      onError?.call('تعذر تشغيل الصوت. تحقق من الإنترنت أو حمّل السورة للاستماع بدون إنترنت.');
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
    _stopRequested = true;
    _player.dispose();
  }
}
