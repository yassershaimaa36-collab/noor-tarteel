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

  group('Full QuranRepository (114 Surahs, 30 Juz, 6236 Ayahs)', () {
    late QuranRepository repo;

    setUpAll(() async {
      repo = QuranRepository();
      await repo.load();
      await repo.ensureTafseerLoaded();
    });

    test('loads all 114 Surahs, 6236 Ayahs, and 30 Juz with aligned words', () {
      expect(repo.surahs.length, 114);
      expect(repo.totalAyahs, 6236);
      expect(repo.allJuzNumbers.length, 30);

      for (final s in repo.surahs) {
        for (final a in s.ayahs) {
          expect(
            a.words.length,
            a.simpleWords.length,
            reason: 'Word count mismatch in ${s.number}:${a.number}',
          );
          expect(a.words, isNotEmpty);
        }
      }

      // Bismillah rules check
      expect(repo.surahByNumber(1)!.showBismillah, isFalse);
      expect(repo.surahByNumber(9)!.showBismillah, isFalse);
      expect(repo.surahByNumber(2)!.showBismillah, isTrue);

      // Juz mapping check
      expect(repo.surahsInJuz(1).map((s) => s.number), containsAll([1, 2]));
      expect(repo.surahsInJuz(30).map((s) => s.number), contains(114));
      expect(repo.surahByNumber(3)!.shortName, 'آل عمران');
    });

    test('supports Surah search, full-Quran Ayah search, and offline Tafseer', () {
      final byArabic = repo.searchSurahs('كهف');
      expect(byArabic.any((s) => s.number == 18), isTrue);

      final byNum = repo.searchSurahs('67');
      expect(byNum.first.number, 67);

      final kursihits = repo.searchAyahs('الله لا اله الا هو الحي القيوم');
      expect(kursihits, isNotEmpty);
      expect(kursihits.first.surah.number, 2);
      expect(kursihits.first.ayah.number, 255);

      // Tafseer available for both kids glossary and Al-Muyassar on all ayahs
      expect(repo.findWordMeaning('ٱلصَّمَدُ', 'الصمد'), isNotNull);
      final tafseer = repo.tafseerForAyah(kursihits.first.ayah.globalNumber);
      expect(tafseer, isNotNull);
      expect(tafseer!.length, greaterThan(20));
    });

    test('RecitationAligner works cleanly on newly added Surahs (Baqarah, Tawbah, Kahf, Mulk)', () {
      for (final pair in [(2, 255), (9, 1), (18, 1), (67, 1)]) {
        final surah = repo.surahByNumber(pair.$1)!;
        final ayah = surah.ayahs.firstWhere((a) => a.number == pair.$2);

        final perfect = RecitationAligner.evaluate(
          ayah: ayah,
          spokenTranscript: ayah.simpleText,
        );
        expect(
          perfect.isMastered,
          isTrue,
          reason: 'Expected perfect match on ${pair.$1}:${pair.$2}',
        );
        expect(perfect.mistakeCount, 0);

        // Skip one word and confirm exactly 1 mistake detected
        final skipped = List<String>.from(ayah.simpleWords)..removeAt(0);
        final partial = RecitationAligner.evaluate(
          ayah: ayah,
          spokenTranscript: skipped.join(' '),
        );
        expect(partial.mistakeCount, 1);
        expect(partial.wordResults.first.status, WordCheckStatus.mistake);
      }
    });
  });
}
