import 'quran_models.dart';

enum WordCheckStatus {
  pending,
  correct,
  mistake,
}

enum HideVerseMode {
  fullVisible,
  partialHidden,
  allHidden,
}

extension HideVerseModeX on HideVerseMode {
  String get arabicLabel {
    switch (this) {
      case HideVerseMode.fullVisible:
        return 'الآية ظاهرة';
      case HideVerseMode.partialHidden:
        return 'إخفاء جزئي';
      case HideVerseMode.allHidden:
        return 'إخفاء كامل';
    }
  }
}

class WordCheckResult {
  final int index;
  final String displayWord;
  final String expectedSimpleWord;
  final WordCheckStatus status;
  final String? spokenWord;
  final TajweedRuleType tajweedRule;

  const WordCheckResult({
    required this.index,
    required this.displayWord,
    required this.expectedSimpleWord,
    required this.status,
    this.spokenWord,
    required this.tajweedRule,
  });
}

class RecitationCheckResult {
  final List<WordCheckResult> wordResults;
  final String recognizedText;
  final double accuracy;
  final int correctCount;
  final int mistakeCount;
  final List<WordCheckResult> mistakes;
  final String mascotFeedback;

  const RecitationCheckResult({
    required this.wordResults,
    required this.recognizedText,
    required this.accuracy,
    required this.correctCount,
    required this.mistakeCount,
    required this.mistakes,
    required this.mascotFeedback,
  });

  bool get isMastered => accuracy >= 0.85 && mistakeCount == 0;
  bool get isGreat => accuracy >= 0.80;
}
