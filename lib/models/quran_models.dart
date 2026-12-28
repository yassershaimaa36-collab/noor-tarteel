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
    required this.level,
    required this.starsReward,
    required this.description,
    required this.emoji,
    required this.showBismillah,
    required this.ayahs,
  });

  factory SurahModel.fromJson(Map<String, dynamic> json) {
    return SurahModel(
      number: json['number'] as int,
      name: json['name'] as String,
      shortName: json['shortName'] as String,
      englishName: json['englishName'] as String,
      revelationType: json['revelationType'] as String,
      numberOfAyahs: json['numberOfAyahs'] as int,
      level: json['level'] as String,
      starsReward: json['starsReward'] as int,
      description: json['description'] as String,
      emoji: json['emoji'] as String,
      showBismillah: json['showBismillah'] as bool,
      ayahs: (json['ayahs'] as List<dynamic>)
          .map((e) => AyahModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AyahModel {
  final int number;
  final int globalNumber;
  final String text;
  final String simpleText;
  final List<String> words;
  final List<String> simpleWords;

  const AyahModel({
    required this.number,
    required this.globalNumber,
    required this.text,
    required this.simpleText,
    required this.words,
    required this.simpleWords,
  });

  factory AyahModel.fromJson(Map<String, dynamic> json) {
    return AyahModel(
      number: json['number'] as int,
      globalNumber: json['globalNumber'] as int,
      text: json['text'] as String,
      simpleText: json['simpleText'] as String,
      words: (json['words'] as List<dynamic>).cast<String>(),
      simpleWords: (json['simpleWords'] as List<dynamic>).cast<String>(),
    );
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
