import 'dart:math';
import '../models/quran_models.dart';
import '../models/recitation_models.dart';
import 'tajweed_analyzer.dart';

/// Normalizes Arabic text and aligns spoken ASR tokens against expected Quran
/// ayah words using dynamic programming + phonetic Levenshtein similarity.
class RecitationAligner {
  RecitationAligner._();

  static final RegExp _tashkeelRegex = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640]',
  );
  static final RegExp _nonArabicOrSpace = RegExp(r'[^\u0621-\u064A\u0671\s]');
  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Normalizes Arabic string for fair Quranic recitation matching:
  /// removes tashkeel, tatweel, unifies alef/ya/hamza variants.
  static String normalizeArabic(String input) {
    var s = input.trim();
    s = s.replaceAll(_tashkeelRegex, '');
    s = s
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ء', '');
    s = s.replaceAll(_nonArabicOrSpace, ' ');
    s = s.replaceAll(_multiSpace, ' ').trim();
    return s;
  }

  /// Similarity score between 0.0 and 1.0 using normalized Levenshtein distance.
  static double wordSimilarity(String expected, String spoken) {
    final a = normalizeArabic(expected);
    final b = normalizeArabic(spoken);
    if (a.isEmpty && b.isEmpty) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    if (a == b) return 1.0;

    final dist = _levenshtein(a, b);
    final maxLen = max(a.length, b.length);
    return 1.0 - (dist / maxLen);
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }

  /// Compares spoken text from ASR against an [AyahModel] and produces per-word
  /// green/red feedback + Tajweed rule tagging.
  static RecitationCheckResult evaluate({
    required AyahModel ayah,
    required String spokenTranscript,
    double matchThreshold = 0.68,
  }) {
    final expectedNorms = ayah.simpleWords.map(normalizeArabic).toList();
    final spokenNorm = normalizeArabic(spokenTranscript);
    final spokenTokens =
        spokenNorm.isEmpty ? <String>[] : spokenNorm.split(' ');

    final n = expectedNorms.length;
    final m = spokenTokens.length;

    // DP sequence alignment (LCS-style weighted by similarity)
    final dp = List.generate(
      n + 1,
      (_) => List<double>.filled(m + 1, 0.0),
    );
    final back = List.generate(
      n + 1,
      (_) => List<int>.filled(m + 1, 0), // 1=diag, 2=up(skip exp), 3=left(skip spk)
    );

    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final sim = wordSimilarity(expectedNorms[i - 1], spokenTokens[j - 1]);
        final diag = dp[i - 1][j - 1] + (sim >= matchThreshold ? sim : sim - 0.5);
        final up = dp[i - 1][j];
        final left = dp[i][j - 1];

        if (diag >= up && diag >= left) {
          dp[i][j] = diag;
          back[i][j] = 1;
        } else if (up >= left) {
          dp[i][j] = up;
          back[i][j] = 2;
        } else {
          dp[i][j] = left;
          back[i][j] = 3;
        }
      }
    }

    // Backtrack aligned spoken word for each expected index
    final alignedSpoken = List<String?>.filled(n, null);
    var i = n;
    var j = m;
    while (i > 0 && j > 0) {
      final move = back[i][j];
      if (move == 1) {
        alignedSpoken[i - 1] = spokenTokens[j - 1];
        i--;
        j--;
      } else if (move == 2) {
        i--;
      } else {
        j--;
      }
    }

    final results = <WordCheckResult>[];
    var correctCount = 0;
    final mistakes = <WordCheckResult>[];

    for (var idx = 0; idx < n; idx++) {
      final displayWord = ayah.words[idx];
      final expectedSimple = ayah.simpleWords[idx];
      final spoken = alignedSpoken[idx];
      final rule = TajweedAnalyzer.detectPrimaryRule(displayWord);

      final isCorrect = spoken != null &&
          wordSimilarity(expectedNorms[idx], spoken) >= matchThreshold;

      final wordRes = WordCheckResult(
        index: idx,
        displayWord: displayWord,
        expectedSimpleWord: expectedSimple,
        status: isCorrect ? WordCheckStatus.correct : WordCheckStatus.mistake,
        spokenWord: spoken,
        tajweedRule: rule,
      );
      results.add(wordRes);
      if (isCorrect) {
        correctCount++;
      } else {
        mistakes.add(wordRes);
      }
    }

    final accuracy = n == 0 ? 0.0 : correctCount / n;
    final feedback = _encouragementFor(accuracy, mistakes.isEmpty);

    return RecitationCheckResult(
      wordResults: results,
      recognizedText: spokenTranscript,
      accuracy: accuracy,
      correctCount: correctCount,
      mistakeCount: mistakes.length,
      mistakes: mistakes,
      mascotFeedback: feedback,
    );
  }

  static String _encouragementFor(double accuracy, bool noMistakes) {
    if (noMistakes) {
      return 'أحسنت يا بطل! قراءة ممتازة ومتقنة 100% 🌟';
    }
    if (accuracy >= 0.75) {
      return 'رائع جداً! اقتربت من الإتقان، دعنا نصحح الكلمة الحمراء معاً.';
    }
    if (accuracy >= 0.45) {
      return 'بداية جميلة يا صديقي! استمع للآية مرة أخرى ثم جرّب التسميع.';
    }
    return 'لا بأس يا بطل، التكرار يجعل الحفظ سهلاً! هيا نستمع معاً أولاً.';
  }
}
