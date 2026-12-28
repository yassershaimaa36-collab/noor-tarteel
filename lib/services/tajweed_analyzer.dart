import '../models/quran_models.dart';

/// Analyzes Uthmani diacritized Arabic words to highlight foundational
/// kid-friendly Tajweed rules: Madd, Ghunnah/Ikhfa, Qalqalah, and Tafkheem.
class TajweedAnalyzer {
  TajweedAnalyzer._();

  static const Set<String> _qalqalahLetters = {'ق', 'ط', 'ب', 'ج', 'د'};
  static const Set<String> _tafkheemLetters = {'خ', 'ص', 'ض', 'غ', 'ط', 'ق', 'ظ'};
  static const String _shaddah = '\u0651';
  static const String _sukun = '\u0652';
  static const String _uthmaniSukun = '\u06E1';
  static const String _maddah = '\u0653';
  static const String _superscriptAlef = '\u0670';

  /// Returns the primary Tajweed rule for a given Uthmani word so children
  /// can spot and remember one clear rule per highlighted word.
  static TajweedRuleType detectPrimaryRule(String uthmaniWord) {
    // 1. Madd (explicit Maddah sign ٓ or superscript dagger alef ٰ)
    if (uthmaniWord.contains(_maddah) || uthmaniWord.contains(_superscriptAlef)) {
      return TajweedRuleType.madd;
    }

    // 2. Ghunnah (نّ or مّ with shaddah, or ikhfa pattern نْ followed by letter)
    if (uthmaniWord.contains('ن$_shaddah') ||
        uthmaniWord.contains('م$_shaddah') ||
        RegExp('ن[$_sukun$_uthmaniSukun]?[تثجدذزسشصضطظفقك]').hasMatch(uthmaniWord)) {
      return TajweedRuleType.ghunnah;
    }

    // 3. Qalqalah (ق ط ب ج د with sukun)
    final chars = uthmaniWord.runes.map((r) => String.fromCharCode(r)).toList();
    for (var i = 0; i < chars.length - 1; i++) {
      if (_qalqalahLetters.contains(chars[i]) &&
          (chars[i + 1] == _sukun || chars[i + 1] == _uthmaniSukun)) {
        return TajweedRuleType.qalqalah;
      }
    }

    // 4. Tafkheem (heavy letters خ ص ض غ ط ق ظ)
    for (final c in chars) {
      if (_tafkheemLetters.contains(c)) {
        return TajweedRuleType.tafkheem;
      }
    }

    // 5. Natural long vowel Madd check (ي / و / ا in mid-word)
    if (uthmaniWord.contains('ِى') ||
        uthmaniWord.contains('ِي') ||
        uthmaniWord.contains('ُو')) {
      return TajweedRuleType.madd;
    }

    return TajweedRuleType.none;
  }

  /// Generates a short spoken/shown Tajweed reminder when a child makes a mistake.
  static String tipForWord(String uthmaniWord, TajweedRuleType rule) {
    switch (rule) {
      case TajweedRuleType.madd:
        return 'انتبه يا بطل لحكم المدّ في "$uthmaniWord": مُدّ الصوت برفق ووضوح.';
      case TajweedRuleType.ghunnah:
        return 'انتبه للغُنّة في "$uthmaniWord": أخرج صوتاً لطيفاً من الأنف بمقدار حركتين.';
      case TajweedRuleType.qalqalah:
        return 'انتبه للقَلقَلة في "$uthmaniWord": انطق الحرف الساكن بنبرة مرتدة خفيفة.';
      case TajweedRuleType.tafkheem:
        return 'انتبه للتفخيم في "$uthmaniWord": فخّم الحرف القوي بصوت ممتلئ.';
      case TajweedRuleType.none:
        return 'أعد نطق كلمة "$uthmaniWord" ببطء ووضوح، ثم جرّب مرة أخرى!';
    }
  }
}
