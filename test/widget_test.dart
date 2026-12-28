import 'package:flutter_test/flutter_test.dart';
import 'package:noor_tarteel/models/quran_models.dart';
import 'package:noor_tarteel/models/recitation_models.dart';
import 'package:noor_tarteel/services/quran_repository.dart';
import 'package:noor_tarteel/services/recitation_aligner.dart';
import 'package:noor_tarteel/services/tajweed_analyzer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RecitationAligner', () {
    const sampleAyah = AyahModel(
      number: 1,
      globalNumber: 6222,
      text: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      simpleText: 'قل هو الله أحد',
      words: ['قُلْ', 'هُوَ', 'ٱللَّهُ', 'أَحَدٌ'],
      simpleWords: ['قل', 'هو', 'الله', 'أحد'],
    );

    test('normalizes diacritics and alef variants accurately', () {
      expect(RecitationAligner.normalizeArabic('ٱللَّهُ'), 'الله');
      expect(RecitationAligner.normalizeArabic('أَحَدٌ'), 'احد');
      expect(RecitationAligner.normalizeArabic('إِنَّآ'), 'انا');
    });

    test('marks all words correct for exact recitation', () {
      final result = RecitationAligner.evaluate(
        ayah: sampleAyah,
        spokenTranscript: 'قل هو الله احد',
      );
      expect(result.isMastered, isTrue);
      expect(result.correctCount, 4);
      expect(result.mistakeCount, 0);
      expect(
        result.wordResults.every((w) => w.status == WordCheckStatus.correct),
        isTrue,
      );
    });

    test('marks skipped word as mistake (red) and keeps others green', () {
      final result = RecitationAligner.evaluate(
        ayah: sampleAyah,
        spokenTranscript: 'قل هو احد',
      );
      expect(result.isMastered, isFalse);
      expect(result.correctCount, 3);
      expect(result.mistakeCount, 1);
      expect(result.wordResults[2].status, WordCheckStatus.mistake);
      expect(result.wordResults[2].expectedSimpleWord, 'الله');
      expect(result.wordResults[0].status, WordCheckStatus.correct);
      expect(result.wordResults[3].status, WordCheckStatus.correct);
    });
  });

  group('TajweedAnalyzer', () {
    test('detects Madd, Ghunnah, Qalqalah, and Tafkheem', () {
      expect(TajweedAnalyzer.detectPrimaryRule('إِنَّآ'), TajweedRuleType.madd);
      expect(TajweedAnalyzer.detectPrimaryRule('ٱلنَّاسِ'), TajweedRuleType.ghunnah);
      expect(TajweedAnalyzer.detectPrimaryRule('خَلَقْ'), TajweedRuleType.qalqalah);
      expect(TajweedAnalyzer.detectPrimaryRule('ٱلصَّمَدُ'), TajweedRuleType.tafkheem);
    });
  });

  group('QuranRepository offline dataset', () {
    test('loads all 17 Surahs and finds kid-friendly meanings', () async {
      final repo = QuranRepository();
      await repo.load();
      expect(repo.surahs.length, 17);
      final totalAyahs =
          repo.surahs.fold<int>(0, (sum, s) => sum + s.ayahs.length);
      expect(totalAyahs, 98);

      for (final s in repo.surahs) {
        for (final a in s.ayahs) {
          expect(
            a.words.length,
            a.simpleWords.length,
            reason: 'Word count mismatch in ${s.number}:${a.number}',
          );
        }
      }

      final meaning = repo.findWordMeaning('ٱلصَّمَدُ', 'الصمد');
      expect(meaning, isNotNull);
      expect(meaning!.meaning, isNotEmpty);
    });
  });
}
