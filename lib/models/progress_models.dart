class SurahProgress {
  final int surahNumber;
  final Set<int> masteredAyahs;
  final int mistakeCount;
  final int attempts;
  final bool completed;

  const SurahProgress({
    required this.surahNumber,
    required this.masteredAyahs,
    required this.mistakeCount,
    required this.attempts,
    required this.completed,
  });

  SurahProgress copyWith({
    Set<int>? masteredAyahs,
    int? mistakeCount,
    int? attempts,
    bool? completed,
  }) {
    return SurahProgress(
      surahNumber: surahNumber,
      masteredAyahs: masteredAyahs ?? this.masteredAyahs,
      mistakeCount: mistakeCount ?? this.mistakeCount,
      attempts: attempts ?? this.attempts,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'masteredAyahs': masteredAyahs.toList(),
        'mistakeCount': mistakeCount,
        'attempts': attempts,
        'completed': completed,
      };

  factory SurahProgress.fromJson(Map<String, dynamic> json) {
    return SurahProgress(
      surahNumber: json['surahNumber'] as int,
      masteredAyahs: ((json['masteredAyahs'] as List<dynamic>?) ?? [])
          .cast<int>()
          .toSet(),
      mistakeCount: (json['mistakeCount'] as int?) ?? 0,
      attempts: (json['attempts'] as int?) ?? 0,
      completed: (json['completed'] as bool?) ?? false,
    );
  }
}

class ChildProgress {
  final String childName;
  final int stars;
  final int streakDays;
  final String? lastPracticeDate;
  final int totalRecitations;
  final int totalMistakes;
  final int tajweedTipsSeen;
  final Set<String> unlockedBadges;
  final Map<int, SurahProgress> surahProgress;
  final Map<String, int> dailyMinutes; // yyyy-MM-dd -> minutes
  final Map<String, int> tajweedMistakes; // ruleName -> count

  const ChildProgress({
    this.childName = 'بطلي الصغير',
    this.stars = 0,
    this.streakDays = 0,
    this.lastPracticeDate,
    this.totalRecitations = 0,
    this.totalMistakes = 0,
    this.tajweedTipsSeen = 0,
    this.unlockedBadges = const {},
    this.surahProgress = const {},
    this.dailyMinutes = const {},
    this.tajweedMistakes = const {},
  });

  int get completedSurahsCount =>
      surahProgress.values.where((p) => p.completed).length;

  int get masteredAyahsCount =>
      surahProgress.values.fold(0, (sum, p) => sum + p.masteredAyahs.length);

  int get level => (stars ~/ 50) + 1;

  double get levelProgress => (stars % 50) / 50.0;

  ChildProgress copyWith({
    String? childName,
    int? stars,
    int? streakDays,
    String? lastPracticeDate,
    int? totalRecitations,
    int? totalMistakes,
    int? tajweedTipsSeen,
    Set<String>? unlockedBadges,
    Map<int, SurahProgress>? surahProgress,
    Map<String, int>? dailyMinutes,
    Map<String, int>? tajweedMistakes,
  }) {
    return ChildProgress(
      childName: childName ?? this.childName,
      stars: stars ?? this.stars,
      streakDays: streakDays ?? this.streakDays,
      lastPracticeDate: lastPracticeDate ?? this.lastPracticeDate,
      totalRecitations: totalRecitations ?? this.totalRecitations,
      totalMistakes: totalMistakes ?? this.totalMistakes,
      tajweedTipsSeen: tajweedTipsSeen ?? this.tajweedTipsSeen,
      unlockedBadges: unlockedBadges ?? this.unlockedBadges,
      surahProgress: surahProgress ?? this.surahProgress,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      tajweedMistakes: tajweedMistakes ?? this.tajweedMistakes,
    );
  }

  Map<String, dynamic> toJson() => {
        'childName': childName,
        'stars': stars,
        'streakDays': streakDays,
        'lastPracticeDate': lastPracticeDate,
        'totalRecitations': totalRecitations,
        'totalMistakes': totalMistakes,
        'tajweedTipsSeen': tajweedTipsSeen,
        'unlockedBadges': unlockedBadges.toList(),
        'surahProgress': surahProgress.map(
          (k, v) => MapEntry(k.toString(), v.toJson()),
        ),
        'dailyMinutes': dailyMinutes,
        'tajweedMistakes': tajweedMistakes,
      };

  factory ChildProgress.fromJson(Map<String, dynamic> json) {
    final spRaw = (json['surahProgress'] as Map<String, dynamic>?) ?? {};
    final sp = <int, SurahProgress>{};
    spRaw.forEach((k, v) {
      final id = int.tryParse(k);
      if (id != null && v is Map<String, dynamic>) {
        sp[id] = SurahProgress.fromJson(v);
      }
    });

    final dmRaw = (json['dailyMinutes'] as Map<String, dynamic>?) ?? {};
    final tmRaw = (json['tajweedMistakes'] as Map<String, dynamic>?) ?? {};

    return ChildProgress(
      childName: (json['childName'] as String?) ?? 'بطلي الصغير',
      stars: (json['stars'] as int?) ?? 0,
      streakDays: (json['streakDays'] as int?) ?? 0,
      lastPracticeDate: json['lastPracticeDate'] as String?,
      totalRecitations: (json['totalRecitations'] as int?) ?? 0,
      totalMistakes: (json['totalMistakes'] as int?) ?? 0,
      tajweedTipsSeen: (json['tajweedTipsSeen'] as int?) ?? 0,
      unlockedBadges: ((json['unlockedBadges'] as List<dynamic>?) ?? [])
          .cast<String>()
          .toSet(),
      surahProgress: sp,
      dailyMinutes: dmRaw.map((k, v) => MapEntry(k, (v as num).toInt())),
      tajweedMistakes: tmRaw.map((k, v) => MapEntry(k, (v as num).toInt())),
    );
  }
}

class AppSettings {
  final String reciterId;
  final double playbackSpeed;
  final int repeatCount;
  final bool tajweedColorsEnabled;
  final bool voiceCorrectionEnabled;
  final int dailyGoalMinutes;
  final String customAsrEndpoint;
  final int lastSurahNumber;
  final int lastAyahIndex;

  const AppSettings({
    this.reciterId = 'husary_muallim',
    this.playbackSpeed = 1.0,
    this.repeatCount = 1,
    this.tajweedColorsEnabled = true,
    this.voiceCorrectionEnabled = true,
    this.dailyGoalMinutes = 10,
    this.customAsrEndpoint = '',
    this.lastSurahNumber = 1,
    this.lastAyahIndex = 0,
  });

  AppSettings copyWith({
    String? reciterId,
    double? playbackSpeed,
    int? repeatCount,
    bool? tajweedColorsEnabled,
    bool? voiceCorrectionEnabled,
    int? dailyGoalMinutes,
    String? customAsrEndpoint,
    int? lastSurahNumber,
    int? lastAyahIndex,
  }) {
    return AppSettings(
      reciterId: reciterId ?? this.reciterId,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      repeatCount: repeatCount ?? this.repeatCount,
      tajweedColorsEnabled: tajweedColorsEnabled ?? this.tajweedColorsEnabled,
      voiceCorrectionEnabled:
          voiceCorrectionEnabled ?? this.voiceCorrectionEnabled,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      customAsrEndpoint: customAsrEndpoint ?? this.customAsrEndpoint,
      lastSurahNumber: lastSurahNumber ?? this.lastSurahNumber,
      lastAyahIndex: lastAyahIndex ?? this.lastAyahIndex,
    );
  }

  Map<String, dynamic> toJson() => {
        'reciterId': reciterId,
        'playbackSpeed': playbackSpeed,
        'repeatCount': repeatCount,
        'tajweedColorsEnabled': tajweedColorsEnabled,
        'voiceCorrectionEnabled': voiceCorrectionEnabled,
        'dailyGoalMinutes': dailyGoalMinutes,
        'customAsrEndpoint': customAsrEndpoint,
        'lastSurahNumber': lastSurahNumber,
        'lastAyahIndex': lastAyahIndex,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      reciterId: (json['reciterId'] as String?) ?? 'husary_muallim',
      playbackSpeed: ((json['playbackSpeed'] as num?) ?? 1.0).toDouble(),
      repeatCount: (json['repeatCount'] as int?) ?? 1,
      tajweedColorsEnabled: (json['tajweedColorsEnabled'] as bool?) ?? true,
      voiceCorrectionEnabled: (json['voiceCorrectionEnabled'] as bool?) ?? true,
      dailyGoalMinutes: (json['dailyGoalMinutes'] as int?) ?? 10,
      customAsrEndpoint: (json['customAsrEndpoint'] as String?) ?? '',
      lastSurahNumber: (json['lastSurahNumber'] as int?) ?? 1,
      lastAyahIndex: (json['lastAyahIndex'] as int?) ?? 0,
    );
  }
}
