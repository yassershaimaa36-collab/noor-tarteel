import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/quran_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mascot_widget.dart';
import 'surah_study_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenSurahs;
  final VoidCallback onOpenRewards;

  const HomeScreen({
    super.key,
    required this.onOpenSurahs,
    required this.onOpenRewards,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final progress = controller.progress;
    final settings = controller.settings;
    final lastSurah =
        controller.repository.surahByNumber(settings.lastSurahNumber);
    final todayMins = controller.todayMinutes();
    final goalRatio = (todayMins / settings.dailyGoalMinutes).clamp(0.0, 1.0);

    final greetingMsg = progress.stars == 0
        ? 'أهلاً بك يا ${progress.childName}! لنبدأ اليوم بحفظ سورة الفاتحة معاً 🌟'
        : 'أحسنت يا بطل! جمعت ${progress.stars} نجمة. هل أنت مستعد لتلاوة اليوم؟';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar with greeting + stars pill
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'السلام عليكم ورحمة الله 🌿',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'نور الترتيل',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onOpenRewards,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentGoldLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.accentGold.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text('⭐', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 5),
                        Text(
                          '${progress.stars}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF9C660C),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Friendly crescent mascot banner
            MascotBanner(
              message: greetingMsg,
              mood: progress.stars >= 50
                  ? MascotMood.celebrating
                  : MascotMood.encouraging,
            ),
            const SizedBox(height: 18),

            // Continue learning hero card
            if (lastSurah != null)
              _ContinueSurahCard(
                surah: lastSurah,
                masteredCount:
                    progress.surahProgress[lastSurah.number]?.masteredAyahs.length ??
                        0,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SurahStudyScreen(
                        surah: lastSurah,
                        initialAyahIndex: settings.lastAyahIndex
                            .clamp(0, lastSurah.ayahs.length - 1),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 18),

            // Daily progress & streak row
            Row(
              children: [
                Expanded(
                  child: _MiniStatCard(
                    icon: '🔥',
                    title: 'أيام الاستمرار',
                    value: '${progress.streakDays} يوم',
                    bg: const Color(0xFFFFF1E6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniStatCard(
                    icon: '📖',
                    title: 'الآيات المتقنة',
                    value: '${progress.masteredAyahsCount} آية',
                    bg: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniStatCard(
                    icon: '🏆',
                    title: 'السور المكتملة',
                    value: '${progress.completedSurahsCount}',
                    bg: AppColors.secondaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Daily goal bar
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'هدف التلاوة اليومي',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '$todayMins / ${settings.dailyGoalMinutes} جلسات',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: goalRatio,
                        minHeight: 11,
                        backgroundColor: AppColors.surfaceSoft,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      goalRatio >= 1.0
                          ? 'مبارك يا بطل! أتممت هدفك اليومي بالكامل 🎉'
                          : 'قليل من المراجعة اليومية يصنع حافظاً متقناً بإذن الله.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Suggested Surahs header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'سور سهلة للبداية',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                TextButton(
                  onPressed: onOpenSurahs,
                  child: const Text(
                    'عرض الكل',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 146,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final ids = [1, 112, 113, 114];
                  final surah = controller.repository.surahByNumber(ids[index]);
                  if (surah == null) return const SizedBox.shrink();
                  final done =
                      progress.surahProgress[surah.number]?.completed ?? false;
                  return _QuickSurahTile(
                    surah: surah,
                    completed: done,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SurahStudyScreen(surah: surah),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueSurahCard extends StatelessWidget {
  final SurahModel surah;
  final int masteredCount;
  final VoidCallback onTap;

  const _ContinueSurahCard({
    required this.surah,
    required this.masteredCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ratio =
        surah.numberOfAyahs == 0 ? 0.0 : masteredCount / surah.numberOfAyahs;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'أكمل حفظك',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Spacer(),
                Text(surah.emoji, style: const TextStyle(fontSize: 28)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'سورة ${surah.shortName}',
              style: const TextStyle(
                fontFamily: 'Amiri',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              surah.description,
              style: TextStyle(
                fontSize: 13.5,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.24),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accentGold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'أتقنت $masteredCount من ${surah.numberOfAyahs} آيات',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.mic_rounded,
                        size: 18,
                        color: AppColors.ink,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'ابدأ التسميع',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String icon;
  final String title;
  final String value;
  final Color bg;

  const _MiniStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSurahTile extends StatelessWidget {
  final SurahModel surah;
  final bool completed;
  final VoidCallback onTap;

  const _QuickSurahTile({
    required this.surah,
    required this.completed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: completed ? AppColors.correct : AppColors.border,
            width: completed ? 1.6 : 1.1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(surah.emoji, style: const TextStyle(fontSize: 26)),
                if (completed)
                  const Icon(
                    Icons.verified_rounded,
                    color: AppColors.correct,
                    size: 20,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              'سورة ${surah.shortName}',
              style: const TextStyle(
                fontFamily: 'Amiri',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            Text(
              '${surah.numberOfAyahs} آيات • ${surah.starsReward}⭐',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
