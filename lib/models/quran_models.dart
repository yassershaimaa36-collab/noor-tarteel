import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum TajweedRuleType {
  none,
  madd,
  ghunnah,
  qalqalah,
  tafkheem,
}

extension TajweedRuleTypeX on TajweedRuleType {
  String get arabicLabel {
    switch (this) {
      case TajweedRuleType.madd:
        return 'المدّ';
      case TajweedRuleType.ghunnah:
        return 'الغُنّة / الإخفاء';
      case TajweedRuleType.qalqalah:
        return 'القَلقَلة';
      case TajweedRuleType.tafkheem:
        return 'التفخيم';
      case TajweedRuleType.none:
        return '';
    }
  }

  String get kidTip {
    switch (this) {
      case TajweedRuleType.madd:
        return 'نُطيل صوت المدّ بمقدار حركتين إلى أربع حركات بهدوء ولطف.';
      case TajweedRuleType.ghunnah:
        return 'يخرج صوت جميل لطيف من الأنف (الخيشوم) بمقدار حركتين.';
      case TajweedRuleType.qalqalah:
        return 'نُقلقل الحرف الساكن بنبرة خفيفة واضحة (ق ط ب ج د).';
      case TajweedRuleType.tafkheem:
        return 'نُفخّم الصوت ونملأ الفم به لأنه من حروف التفخيم القوية.';
      case TajweedRuleType.none:
        return '';
    }
  }

  Color get color {
    switch (this) {
      case TajweedRuleType.madd:
        return AppColors.tajweedMadd;
      case TajweedRuleType.ghunnah:
        return AppColors.tajweedGhunnah;
      case TajweedRuleType.qalqalah:
        return AppColors.tajweedQalqalah;
      case TajweedRuleType.tafkheem:
        return AppColors.tajweedTafkheem;
      case TajweedRuleType.none:
        return AppColors.ink;
    }
  }
}

class SurahModel {
  final int number;
  final String name;
  final String shortName;
  final String englishName;
  final String revelationType;
  final int numberOfAyahs;
  final List<int> juzNumbers;
  final String level;
  final int starsReward;
  final String description;
  final String emoji;
  final bool showBismillah;
  final List<AyahModel> ayahs;

  const SurahModel({
    required this.number,
    required this.name,
    required this.shortName,
    required this.englishName,
    required this.revelationType,
    required this.numberOfAyahs,
    this.juzNumbers = const [1],
    required this.level,
    required this.starsReward,
    required this.description,
    required this.emoji,
    required this.showBismillah,
    required this.ayahs,
  });

  factory SurahModel.fromCompactJson(Map<String, dynamic> json) {
    return SurahModel(
      number: json['n'] as int,
      name: json['name'] as String,
      shortName: json['sn'] as String,
      englishName: json['en'] as String,
      revelationType: json['rt'] as String,
      numberOfAyahs: json['c'] as int,
      juzNumbers: (json['jz'] as List<dynamic>).cast<int>(),
      level: json['lv'] as String,
      starsReward: json['sr'] as int,
      description: json['d'] as String,
      emoji: json['em'] as String,
      showBismillah: json['bm'] as bool,
      ayahs: (json['a'] as List<dynamic>)
          .map((e) => AyahModel.fromCompactJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AyahModel {
  final int number;
  final int globalNumber;
  final int juz;
  final int page;
  final String text;
  final String simpleText;
  final List<String> words;
  final List<String> simpleWords;

  const AyahModel({
    required this.number,
    required this.globalNumber,
    this.juz = 1,
    this.page = 1,
    required this.text,
    required this.simpleText,
    required this.words,
    required this.simpleWords,
  });

  factory AyahModel.fromCompactJson(Map<String, dynamic> json) {
    final text = json['t'] as String;
    final simple = json['s'] as String;
    return AyahModel(
      number: json['n'] as int,
      globalNumber: json['g'] as int,
      juz: (json['j'] as int?) ?? 1,
      page: (json['p'] as int?) ?? 1,
      text: text,
      simpleText: simple,
      words: text.split(' '),
      simpleWords: simple.split(' '),
    );
  }
}

class AyahRef {
  final SurahModel surah;
  final int ayahIndex;
  final AyahModel ayah;

  const AyahRef({
    required this.surah,
    required this.ayahIndex,
    required this.ayah,
  });
}

class JuzInfo {
  final int number;
  final String arabicTitle;
  final String startHint;

  const JuzInfo({
    required this.number,
    required this.arabicTitle,
    required this.startHint,
  });

  static const List<String> _ordinalNames = [
    'الأول',
    'الثاني',
    'الثالث',
    'الرابع',
    'الخامس',
    'السادس',
    'السابع',
    'الثامن',
    'التاسع',
    'العاشر',
    'الحادي عشر',
    'الثاني عشر',
    'الثالث عشر',
    'الرابع عشر',
    'الخامس عشر',
    'السادس عشر',
    'السابع عشر',
    'الثامن عشر',
    'التاسع عشر',
    'العشرون',
    'الحادي والعشرون',
    'الثاني والعشرون',
    'الثالث والعشرون',
    'الرابع والعشرون',
    'الخامس والعشرون',
    'السادس والعشرون',
    'السابع والعشرون',
    'الثامن والعشرون',
    'التاسع والعشرون',
    'الثلاثون (عمّ)',
  ];

  static String titleFor(int juzNumber) {
    if (juzNumber < 1 || juzNumber > 30) return 'الجزء $juzNumber';
    return 'الجزء ${_ordinalNames[juzNumber - 1]}';
  }
}

class WordMeaning {
  final String word;
  final String meaning;
  final String example;

  const WordMeaning({
    required this.word,
    required this.meaning,
    required this.example,
  });
}

class ReciterInfo {
  final String id;
  final String name;
  final String subtitle;
  final String folder;

  const ReciterInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.folder,
  });

  String ayahUrl(int surahNumber, int ayahNumber) {
    final s = surahNumber.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$folder/$s$a.mp3';
  }

  static const List<ReciterInfo> available = [
    ReciterInfo(
      id: 'husary_muallim',
      name: 'الشيخ الحصري (المعلّم)',
      subtitle: 'قراءة تعليمية بطيئة ومجودة للأطفال',
      folder: 'Husary_Muallim_128kbps',
    ),
    ReciterInfo(
      id: 'minshawy_teacher',
      name: 'الشيخ المنشاوي (المعلّم)',
      subtitle: 'صوت خاشع متقن للتكرار والحفظ',
      folder: 'Minshawy_Teacher_128kbps',
    ),
    ReciterInfo(
      id: 'alafasy',
      name: 'الشيخ مشاري العفاسي',
      subtitle: 'تلاوة عذبة وواضحة',
      folder: 'Alafasy_128kbps',
    ),
  ];

  static ReciterInfo byId(String id) {
    return available.firstWhere(
      (r) => r.id == id,
      orElse: () => available.first,
    );
  }
}

class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final int requiredValue;

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.requiredValue,
  });

  static const List<AchievementBadge> catalog = [
    AchievementBadge(
      id: 'first_ayah',
      title: 'أول خطوة مباركة',
      description: 'أتممت تسميع أول آية بنجاح!',
      emoji: '🌱',
      requiredValue: 1,
    ),
    AchievementBadge(
      id: 'five_ayahs',
      title: 'قارئ مجتهد',
      description: 'أتممت حفظ وتسميع 5 آيات.',
      emoji: '⭐',
      requiredValue: 5,
    ),
    AchievementBadge(
      id: 'first_surah',
      title: 'بطل أول سورة',
      description: 'أتممت سورة كاملة بدون أخطاء أو بإتقان.',
      emoji: '🏆',
      requiredValue: 1,
    ),
    AchievementBadge(
      id: 'three_surahs',
      title: 'نجم جزء عمّ',
      description: 'أتقنت 3 سور كاملة يا بطل!',
      emoji: '🌟',
      requiredValue: 3,
    ),
    AchievementBadge(
      id: 'tajweed_friend',
      title: 'صديق التجويد',
      description: 'استخدمت التلاوة بالتجويد الملون وتعلمت 5 أحكام.',
      emoji: '🎨',
      requiredValue: 5,
    ),
    AchievementBadge(
      id: 'streak_3',
      title: 'بطل الاستمرار',
      description: 'واظبت على القراءة 3 أيام متتالية.',
      emoji: '🔥',
      requiredValue: 3,
    ),
    AchievementBadge(
      id: 'hundred_stars',
      title: 'جامع النجوم',
      description: 'جمعت أكثر من 100 نجمة ذهبية!',
      emoji: '👑',
      requiredValue: 100,
    ),
  ];
}
