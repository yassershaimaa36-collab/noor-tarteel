import 'package:material_ui/material_ui.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';

Future<void> showWordMeaningSheet({
  required BuildContext context,
  required String displayWord,
  required WordMeaning? meaning,
  String? ayahTafseer,
  required TajweedRuleType tajweedRule,
  required VoidCallback onListen,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                displayWord,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: tajweedRule != TajweedRuleType.none
                      ? tajweedRule.color
                      : AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 10),
              if (meaning != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text('💡', style: TextStyle(fontSize: 18)),
                          SizedBox(width: 6),
                          Text(
                            'المعنى البسيط للأطفال:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        meaning.meaning,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.55,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      if (meaning.example.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.accentGoldLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'مثال: ${meaning.example}',
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (ayahTafseer != null && ayahTafseer.isNotEmpty) ...[
                if (meaning != null) const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text('📖', style: TextStyle(fontSize: 17)),
                          SizedBox(width: 6),
                          Text(
                            'التفسير الميسّر للآية:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ayahTafseer,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.65,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (meaning == null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'كلمة قرآنية جميلة! استمع لنطقها جيداً وحاول ترديدها بهدوء مع القارئ.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.55,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
              if (tajweedRule != TajweedRuleType.none) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tajweedRule.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: tajweedRule.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.music_note_rounded, color: tajweedRule.color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حكم التجويد: ${tajweedRule.arabicLabel}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: tajweedRule.color,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tajweedRule.kidTip,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onListen,
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('استمع لنطق الكلمة'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('إغلاق'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
