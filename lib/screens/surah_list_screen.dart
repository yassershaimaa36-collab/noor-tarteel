import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import 'surah_study_screen.dart';

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  String _filterLevel = 'الكل';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final levels = ['الكل', 'أساسي', 'مبتدئ', 'متوسط', 'متقدم'];

    final filtered = _filterLevel == 'الكل'
        ? controller.surahs
        : controller.surahs.where((s) => s.level == _filterLevel).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مكتبة السور للحفظ',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'النصوص محفوظة بدون إنترنت، وحمّل الصوت للاستماع في أي وقت!',
                  style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: levels.map((lvl) {
                      final selected = _filterLevel == lvl;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(lvl),
                          selected: selected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppColors.ink,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          onSelected: (_) => setState(() => _filterLevel = lvl),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final surah = filtered[index];
                final sp = controller.progress.surahProgress[surah.number];
                final mastered = sp?.masteredAyahs.length ?? 0;
                final completed = sp?.completed ?? false;
                final downloaded = controller.isSurahDownloaded(surah.number);
                final dlProgress = controller.downloadProgressFor(surah.number);
                final ratio = surah.numberOfAyahs == 0
                    ? 0.0
                    : (mastered / surah.numberOfAyahs).clamp(0.0, 1.0);

                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SurahStudyScreen(surah: surah),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: completed
                                  ? AppColors.correctBg
                                  : AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                surah.emoji,
                                style: const TextStyle(fontSize: 26),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'سورة ${surah.shortName}',
                                      style: const TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceSoft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        surah.level,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                    if (completed) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 18,
                                        color: AppColors.correct,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${surah.revelationType} • ${surah.numberOfAyahs} آيات • +${surah.starsReward} نجمة',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 6,
                                    backgroundColor: AppColors.surfaceSoft,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      completed
                                          ? AppColors.correct
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Offline audio download button
                          if (dlProgress != null)
                            SizedBox(
                              width: 38,
                              height: 38,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: dlProgress,
                                    strokeWidth: 3,
                                    color: AppColors.primary,
                                  ),
                                  Text(
                                    '${(dlProgress * 100).round()}%',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            IconButton(
                              tooltip: downloaded
                                  ? 'الصوت محمّل بدون إنترنت'
                                  : 'تحميل الصوت للاستخدام بدون إنترنت',
                              onPressed: downloaded
                                  ? null
                                  : () async {
                                      final ok =
                                          await controller.downloadSurah(surah);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok
                                                ? 'تم تحميل صوت سورة ${surah.shortName} للاستماع بدون إنترنت ✅'
                                                : 'تعذر تحميل الصوت الآن. تأكد من الاتصال بالإنترنت.',
                                          ),
                                        ),
                                      );
                                    },
                              icon: Icon(
                                downloaded
                                    ? Icons.offline_pin_rounded
                                    : Icons.cloud_download_outlined,
                                color: downloaded
                                    ? AppColors.correct
                                    : AppColors.primary,
                                size: 28,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
