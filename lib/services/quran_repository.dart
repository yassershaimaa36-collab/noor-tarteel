import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import 'recitation_aligner.dart';

class QuranRepository {
  List<SurahModel> _surahs = [];
  Map<int, SurahModel> _surahByNum = {};
  Map<int, List<AyahRef>> _ayahsByJuz = {};
  Map<String, String>? _normalizedAyahText; // built lazily on first search
  Map<String, WordMeaning> _tafseer = {};
  Map<String, String>? _muyassar;
  bool _loaded = false;

  List<SurahModel> get surahs => _surahs;
  bool get isLoaded => _loaded;
  int get totalAyahs =>
      _surahs.fold(0, (sum, s) => sum + s.numberOfAyahs);

  List<int> get allJuzNumbers => List<int>.generate(30, (i) => i + 1);

  Future<void> load() async {
    if (_loaded) return;

    // Load plain JSON directly (APK ZIP already compresses it ~75%, avoiding
    // Android aapt2 stripping .gz extensions inside flutter_assets).
    final quranStr = await rootBundle.loadString('assets/data/quran_full.json');
    final quranMap = json.decode(quranStr) as Map<String, dynamic>;
    final list = (quranMap['surahs'] as List<dynamic>)
        .map((e) => SurahModel.fromCompactJson(e as Map<String, dynamic>))
        .toList();

    final byNum = <int, SurahModel>{};
    final byJuz = <int, List<AyahRef>>{};

    for (final s in list) {
      byNum[s.number] = s;
      for (var i = 0; i < s.ayahs.length; i++) {
        final a = s.ayahs[i];
        byJuz.putIfAbsent(a.juz, () => []).add(
              AyahRef(surah: s, ayahIndex: i, ayah: a),
            );
      }
    }

    // Load kid-friendly word glossary
    final tafseerStr =
        await rootBundle.loadString('assets/data/kids_tafseer.json');
    final tafseerMap = json.decode(tafseerStr) as Map<String, dynamic>;
    final dictionary = <String, WordMeaning>{};
    tafseerMap.forEach((key, value) {
      final map = value as Map<String, dynamic>;
      final normalizedKey = RecitationAligner.normalizeArabic(key);
      dictionary[normalizedKey] = WordMeaning(
        word: key,
        meaning: (map['meaning'] as String?) ?? '',
        example: (map['example'] as String?) ?? '',
      );
    });

    _surahs = list;
    _surahByNum = byNum;
    _ayahsByJuz = byJuz;
    _tafseer = dictionary;
    _loaded = true;
  }

  /// Lazily loads the full Arabic Tafseer (Al-Muyassar) for all 6,236 ayahs.
  Future<void> ensureTafseerLoaded() async {
    if (_muyassar != null) return;
    final raw = await rootBundle.loadString('assets/data/muyassar_full.json');
    final map = json.decode(raw) as Map<String, dynamic>;
    _muyassar = map.map((k, v) => MapEntry(k, v as String));
  }

  Map<String, String> _ensureNormalizedIndex() {
    final existing = _normalizedAyahText;
    if (existing != null) return existing;
    final normCache = <String, String>{};
    for (final s in _surahs) {
      for (final a in s.ayahs) {
        normCache['${s.number}:${a.number}'] =
            RecitationAligner.normalizeArabic(a.simpleText);
      }
    }
    _normalizedAyahText = normCache;
    return normCache;
  }

  String? tafseerForAyah(int globalNumber) {
    return _muyassar?[globalNumber.toString()];
  }

  SurahModel? surahByNumber(int number) {
    return _surahByNum[number] ?? (_surahs.isNotEmpty ? _surahs.first : null);
  }

  /// Returns all ayahs belonging to a specific Juz (1..30) in Mushaf order.
  List<AyahRef> ayahsInJuz(int juzNumber) {
    return _ayahsByJuz[juzNumber] ?? const [];
  }

  /// Returns distinct Surahs that appear in a given Juz.
  List<SurahModel> surahsInJuz(int juzNumber) {
    final seen = <int>{};
    final result = <SurahModel>[];
    for (final ref in ayahsInJuz(juzNumber)) {
      if (seen.add(ref.surah.number)) {
        result.add(ref.surah);
      }
    }
    return result;
  }

  /// Returns the starting ayah index inside [surah] for a specific [juzNumber].
  int firstAyahIndexInJuz(SurahModel surah, int juzNumber) {
    for (var i = 0; i < surah.ayahs.length; i++) {
      if (surah.ayahs[i].juz == juzNumber) return i;
    }
    return 0;
  }

  /// Fast Surah search by Arabic name (diacritic-insensitive), number, or English name.
  List<SurahModel> searchSurahs(String query) {
    final q = query.trim();
    if (q.isEmpty) return _surahs;
    final normQ = RecitationAligner.normalizeArabic(q);
    final lowerQ = q.toLowerCase();
    final numQ = int.tryParse(q);

    return _surahs.where((s) {
      if (numQ != null) return s.number == numQ;
      if (normQ.isNotEmpty &&
          (RecitationAligner.normalizeArabic(s.shortName).contains(normQ) ||
              RecitationAligner.normalizeArabic(s.name).contains(normQ))) {
        return true;
      }
      if (s.englishName.toLowerCase().contains(lowerQ)) return true;
      return false;
    }).toList();
  }

  /// Fast full-Quran Ayah text search across all 6,236 verses.
  List<AyahRef> searchAyahs(String query, {int limit = 40}) {
    final normQ = RecitationAligner.normalizeArabic(query);
    if (normQ.length < 2) return const [];

    final normIndex = _ensureNormalizedIndex();
    final hits = <AyahRef>[];
    for (final s in _surahs) {
      for (var i = 0; i < s.ayahs.length; i++) {
        final a = s.ayahs[i];
        final normText = normIndex['${s.number}:${a.number}'] ?? '';
        if (normText.contains(normQ)) {
          hits.add(AyahRef(surah: s, ayahIndex: i, ayah: a));
          if (hits.length >= limit) return hits;
        }
      }
    }
    return hits;
  }

  WordMeaning? findWordMeaning(String rawWord, String simpleWord) {
    final candidates = <String>{
      RecitationAligner.normalizeArabic(simpleWord),
      RecitationAligner.normalizeArabic(rawWord),
    };

    for (final c in candidates) {
      if (_tafseer.containsKey(c)) return _tafseer[c];
      for (final prefix in [
        'وال',
        'فال',
        'بال',
        'كال',
        'لل',
        'ال',
        'و',
        'ف',
        'ب',
        'ل',
        'ك',
      ]) {
        if (c.startsWith(prefix) && c.length - prefix.length >= 2) {
          final stripped = c.substring(prefix.length);
          if (_tafseer.containsKey(stripped)) return _tafseer[stripped];
          final withAl = 'ال$stripped';
          if (_tafseer.containsKey(withAl)) return _tafseer[withAl];
        }
      }
    }
    return null;
  }

  bool hasMeaning(String rawWord, String simpleWord) {
    return findWordMeaning(rawWord, simpleWord) != null;
  }
}
