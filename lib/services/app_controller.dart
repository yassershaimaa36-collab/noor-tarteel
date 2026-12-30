import 'package:flutter/foundation.dart';
import '../models/progress_models.dart';
import '../models/quran_models.dart';
import '../models/recitation_models.dart';
import 'audio_service.dart';
import 'progress_store.dart';
import 'quran_repository.dart';
import 'tts_service.dart';

class AppController extends ChangeNotifier {
  final QuranRepository repository = QuranRepository();
  final ProgressStore _store = ProgressStore();
  final QuranAudioService audio = QuranAudioService();
  final TtsService tts = TtsService();

  ChildProgress _progress = const ChildProgress();
  AppSettings _settings = const AppSettings();
  bool _initialized = false;
  String? _initError;

  final Map<int, int> _cachedCountsBySurah = {};
  final Map<int, int> _cachedBytesBySurah = {};
  final Map<int, double> _downloadProgress = {};
  final Map<int, double> _juzDownloadProgress = {};
  int _cacheBytes = 0;

  bool get isInitialized => _initialized;
  String? get initError => _initError;
  ChildProgress get progress => _progress;
  AppSettings get settings => _settings;
  List<SurahModel> get surahs => repository.surahs;
  ReciterInfo get currentReciter => ReciterInfo.byId(_settings.reciterId);
  int get cacheBytes => _cacheBytes;

  bool isSurahDownloaded(int surahNumber) {
    final surah = repository.surahByNumber(surahNumber);
    if (surah == null) return false;
    final count = _cachedCountsBySurah[surahNumber] ?? 0;
    return count >= surah.numberOfAyahs;
  }

  int cachedAyahCountForSurah(int surahNumber) =>
      _cachedCountsBySurah[surahNumber] ?? 0;

  int cachedBytesForSurah(int surahNumber) =>
      _cachedBytesBySurah[surahNumber] ?? 0;

  bool isJuzDownloaded(int juzNumber) {
    final surahs = repository.surahsInJuz(juzNumber);
    if (surahs.isEmpty) return false;
    return surahs.every((s) => isSurahDownloaded(s.number));
  }

  int cachedBytesForJuz(int juzNumber) {
    var total = 0;
    for (final s in repository.surahsInJuz(juzNumber)) {
      total += _cachedBytesBySurah[s.number] ?? 0;
    }
    return total;
  }

  double? downloadProgressFor(int surahNumber) => _downloadProgress[surahNumber];
  double? juzDownloadProgressFor(int juzNumber) =>
      _juzDownloadProgress[juzNumber];

  Future<void> init() async {
    if (_initialized) return;
    _initError = null;
    audio.onStateChanged = notifyListeners;

    try {
      await repository.load();
    } catch (e, st) {
      debugPrint('Repository load failed: $e\n$st');
      _initError = 'تعذّر تحميل بيانات المصحف: $e';
      notifyListeners();
      return;
    }

    try {
      _progress = await _store.loadProgress();
    } catch (e) {
      debugPrint('Progress load failed: $e');
    }

    try {
      _settings = await _store.loadSettings();
    } catch (e) {
      debugPrint('Settings load failed: $e');
    }

    _initialized = true;
    notifyListeners();

    // Never block app launch on TTS engine binding, Tafseer, or disk cache scan.
    tts
        .init()
        .timeout(const Duration(seconds: 5), onTimeout: () {})
        .catchError((_) {});
    repository.ensureTafseerLoaded().catchError((_) {});
    refreshDownloadStatuses().catchError((_) {});
  }

  Future<void> retryInit() async {
    _initialized = false;
    _initError = null;
    notifyListeners();
    await init();
  }

  Future<void> refreshDownloadStatuses() async {
    final scan = await audio.scanCacheForReciter(currentReciter.id);
    _cachedCountsBySurah
      ..clear()
      ..addAll(scan.countsBySurah);
    _cachedBytesBySurah
      ..clear()
      ..addAll(scan.bytesBySurah);
    _cacheBytes = scan.totalBytes;
    notifyListeners();
  }

  Future<bool> downloadSurah(SurahModel surah) async {
    _downloadProgress[surah.number] = 0.02;
    notifyListeners();

    final ok = await audio.downloadSurah(
      reciter: currentReciter,
      surah: surah,
      onProgress: (p) {
        _downloadProgress[surah.number] = p;
        notifyListeners();
      },
    );

    _downloadProgress.remove(surah.number);
    await refreshDownloadStatuses();
    return ok;
  }

  Future<bool> downloadJuz(int juzNumber) async {
    final ayahs = repository.ayahsInJuz(juzNumber);
    if (ayahs.isEmpty) return false;
    _juzDownloadProgress[juzNumber] = 0.01;
    notifyListeners();

    final ok = await audio.downloadJuz(
      reciter: currentReciter,
      juzAyahs: ayahs,
      onProgress: (p, _, _) {
        _juzDownloadProgress[juzNumber] = p;
        notifyListeners();
      },
    );

    _juzDownloadProgress.remove(juzNumber);
    await refreshDownloadStatuses();
    return ok;
  }

  void cancelDownload() {
    audio.cancelDownload();
    _downloadProgress.clear();
    _juzDownloadProgress.clear();
    notifyListeners();
  }

  Future<void> deleteSurahCache(int surahNumber) async {
    await audio.deleteSurahCache(currentReciter.id, surahNumber);
    await refreshDownloadStatuses();
  }

  Future<void> deleteJuzCache(int juzNumber) async {
    final ayahs = repository.ayahsInJuz(juzNumber);
    await audio.deleteJuzCache(currentReciter.id, ayahs);
    await refreshDownloadStatuses();
  }

  Future<void> clearAudioCache() async {
    await audio.clearAllCache();
    _cachedCountsBySurah.clear();
    _cachedBytesBySurah.clear();
    _cacheBytes = 0;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    final reciterChanged = updated.reciterId != _settings.reciterId;
    _settings = updated;
    await _store.saveSettings(_settings);
    notifyListeners();
    if (reciterChanged) {
      await refreshDownloadStatuses();
    }
  }

  Future<void> updateChildName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _progress = _progress.copyWith(childName: trimmed);
    await _store.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> recordLastOpened(int surahNumber, int ayahIndex) async {
    _settings = _settings.copyWith(
      lastSurahNumber: surahNumber,
      lastAyahIndex: ayahIndex,
    );
    await _store.saveSettings(_settings);
    notifyListeners();
  }

  /// Records a recitation attempt, updates stars, streak, Tajweed mistakes,
  /// daily minutes, and returns any newly unlocked badges!
  Future<List<AchievementBadge>> recordRecitation({
    required SurahModel surah,
    required AyahModel ayah,
    required RecitationCheckResult result,
  }) async {
    final today = _todayKey();
    final newStreak = _calculateStreak(
      _progress.lastPracticeDate,
      today,
      _progress.streakDays,
    );

    final spMap = Map<int, SurahProgress>.from(_progress.surahProgress);
    final existing = spMap[surah.number] ??
        SurahProgress(
          surahNumber: surah.number,
          masteredAyahs: const {},
          mistakeCount: 0,
          attempts: 0,
          completed: false,
        );

    final mastered = Set<int>.from(existing.masteredAyahs);
    var earnedStars = 2;
    if (result.isGreat) {
      mastered.add(ayah.number);
      earnedStars = result.isMastered ? 10 : 6;
    }

    final newlyCompletedSurah =
        !existing.completed && mastered.length >= surah.numberOfAyahs;
    if (newlyCompletedSurah) {
      earnedStars += surah.starsReward;
    }

    spMap[surah.number] = existing.copyWith(
      masteredAyahs: mastered,
      mistakeCount: existing.mistakeCount + result.mistakeCount,
      attempts: existing.attempts + 1,
      completed: existing.completed || newlyCompletedSurah,
    );

    final dm = Map<String, int>.from(_progress.dailyMinutes);
    dm[today] = (dm[today] ?? 0) + 1;

    final tm = Map<String, int>.from(_progress.tajweedMistakes);
    var tajweedSeenDelta = 0;
    for (final m in result.mistakes) {
      if (m.tajweedRule != TajweedRuleType.none) {
        final label = m.tajweedRule.arabicLabel;
        tm[label] = (tm[label] ?? 0) + 1;
        tajweedSeenDelta++;
      }
    }

    final updated = _progress.copyWith(
      stars: _progress.stars + earnedStars,
      streakDays: newStreak,
      lastPracticeDate: today,
      totalRecitations: _progress.totalRecitations + 1,
      totalMistakes: _progress.totalMistakes + result.mistakeCount,
      tajweedTipsSeen: _progress.tajweedTipsSeen + tajweedSeenDelta,
      surahProgress: spMap,
      dailyMinutes: dm,
      tajweedMistakes: tm,
    );

    final newlyUnlocked = _checkNewBadges(updated);
    final badgeIds = Set<String>.from(updated.unlockedBadges)
      ..addAll(newlyUnlocked.map((b) => b.id));

    _progress = updated.copyWith(unlockedBadges: badgeIds);
    await _store.saveProgress(_progress);
    notifyListeners();
    return newlyUnlocked;
  }

  Future<void> resetAllProgress() async {
    _progress = ChildProgress(childName: _progress.childName);
    await _store.saveProgress(_progress);
    notifyListeners();
  }

  int todayMinutes() => _progress.dailyMinutes[_todayKey()] ?? 0;

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int _calculateStreak(String? lastDate, String today, int currentStreak) {
    if (lastDate == today) return currentStreak == 0 ? 1 : currentStreak;
    if (lastDate == null) return 1;
    final prev = DateTime.tryParse(lastDate);
    final curr = DateTime.tryParse(today);
    if (prev == null || curr == null) return 1;
    final diff = curr.difference(prev).inDays;
    if (diff == 1) return currentStreak + 1;
    return 1;
  }

  List<AchievementBadge> _checkNewBadges(ChildProgress p) {
    final newly = <AchievementBadge>[];
    for (final badge in AchievementBadge.catalog) {
      if (p.unlockedBadges.contains(badge.id)) continue;
      bool earned = false;
      switch (badge.id) {
        case 'first_ayah':
          earned = p.masteredAyahsCount >= 1;
          break;
        case 'five_ayahs':
          earned = p.masteredAyahsCount >= 5;
          break;
        case 'first_surah':
          earned = p.completedSurahsCount >= 1;
          break;
        case 'three_surahs':
          earned = p.completedSurahsCount >= 3;
          break;
        case 'tajweed_friend':
          earned = p.tajweedTipsSeen >= 5;
          break;
        case 'streak_3':
          earned = p.streakDays >= 3;
          break;
        case 'hundred_stars':
          earned = p.stars >= 100;
          break;
      }
      if (earned) newly.add(badge);
    }
    return newly;
  }

  @override
  void dispose() {
    audio.dispose();
    tts.dispose();
    super.dispose();
  }
}
