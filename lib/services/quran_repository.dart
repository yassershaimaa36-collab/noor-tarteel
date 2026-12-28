import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import 'recitation_aligner.dart';

class QuranRepository {
  List<SurahModel> _surahs = [];
  Map<String, WordMeaning> _tafseer = {};
  bool _loaded = false;

  List<SurahModel> get surahs => _surahs;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;

    final quranStr = await rootBundle.loadString('assets/data/quran_kids.json');
    final quranMap = json.decode(quranStr) as Map<String, dynamic>;
    final list = (quranMap['surahs'] as List<dynamic>)
        .map((e) => SurahModel.fromJson(e as Map<String, dynamic>))
        .toList();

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
    _tafseer = dictionary;
    _loaded = true;
  }

  SurahModel? surahByNumber(int number) {
    for (final s in _surahs) {
      if (s.number == number) return s;
    }
    return _surahs.isNotEmpty ? _surahs.first : null;
  }

  WordMeaning? findWordMeaning(String rawWord, String simpleWord) {
    final candidates = <String>{
      RecitationAligner.normalizeArabic(simpleWord),
      RecitationAligner.normalizeArabic(rawWord),
    };

    for (final c in candidates) {
      if (_tafseer.containsKey(c)) return _tafseer[c];
      // Try stripping common Arabic prefixes (و، ف، ب، ل، ك، ال)
      for (final prefix in ['وال', 'فال', 'بال', 'كال', 'لل', 'ال', 'و', 'ف', 'ب', 'ل', 'ك']) {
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
