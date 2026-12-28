import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/quran_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mascot_widget.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final progress = controller.progress;
    final nextLevelStars = progress.level * 50;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'نجومي وأوسمتي 🏆',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 14),

            MascotBanner(
              mood: MascotMood.celebrating,
              message: progress.unlockedBadges.isEmpty
                  ? 'كل آية تحفظها تمنحك نجوماً ذهبية وتفتح لك أوسمة رائعة يا بطل!'
                  : 'فخور بك جداً يا ${progress.childName}! فتحت ${progress.unlockedBadges.length} من ${AchievementBadge.catalog.length} أوسمة 🌟',
            ),
            const SizedBox(height: 16),

            // Level & Stars Hero Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFEAB5), Color(0xFFFFD679)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.accentGold.withValues(alpha: 0.7),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المستوى ${progress.level}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF5A3B08),
                            ),
                          ),
                          const Text(
                            'بطل القرآن الصغير',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF7A5312),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          '${progress.stars} ⭐',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF9C660C),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress.levelProgress.clamp(0.0, 1.0),
                      minHeight: 11,
                      backgroundColor: Colors.white.withValues(alpha: 0.6),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'المتبقي للمستوى التالي: ${nextLevelStars - progress.stars} نجمة',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B470D),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            const Text(
              'مجموعة الأوسمة',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.96,
              ),
              itemCount: AchievementBadge.catalog.length,
              itemBuilder: (context, index) {
                final badge = AchievementBadge.catalog[index];
                final unlocked = progress.unlockedBadges.contains(badge.id);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: unlocked ? AppColors.surface : AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: unlocked ? AppColors.accentGold : AppColors.border,
                      width: unlocked ? 1.8 : 1.0,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(
                        opacity: unlocked ? 1.0 : 0.35,
                        child: Text(
                          badge.emoji,
                          style: const TextStyle(fontSize: 42),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        badge.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: unlocked ? AppColors.ink : AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        badge.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: unlocked
                              ? AppColors.correctBg
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unlocked ? 'مفتوح ✅' : 'مقفل 🔒',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? AppColors.correct
                                : AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
