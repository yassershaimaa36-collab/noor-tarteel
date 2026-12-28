import 'package:material_ui/material_ui.dart';
import '../models/quran_models.dart';
import '../models/recitation_models.dart';
import '../theme/app_theme.dart';

class TajweedWordChip extends StatelessWidget {
  final String uthmaniWord;
  final WordCheckStatus checkStatus;
  final TajweedRuleType tajweedRule;
  final bool showTajweedColors;
  final bool isHidden;
  final bool hasMeaning;
  final VoidCallback onTap;

  const TajweedWordChip({
    super.key,
    required this.uthmaniWord,
    required this.checkStatus,
    required this.tajweedRule,
    required this.showTajweedColors,
    required this.isHidden,
    required this.hasMeaning,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color textColor;

    if (checkStatus == WordCheckStatus.correct) {
      bg = AppColors.correctBg;
      border = AppColors.correct;
      textColor = AppColors.correct;
    } else if (checkStatus == WordCheckStatus.mistake) {
      bg = AppColors.mistakeBg;
      border = AppColors.mistake;
      textColor = AppColors.mistake;
    } else if (isHidden) {
      bg = AppColors.surfaceSoft;
      border = AppColors.border;
      textColor = AppColors.inkMuted;
    } else {
      bg = showTajweedColors && tajweedRule != TajweedRuleType.none
          ? tajweedRule.color.withValues(alpha: 0.08)
          : Colors.transparent;
      border = showTajweedColors && tajweedRule != TajweedRuleType.none
          ? tajweedRule.color.withValues(alpha: 0.25)
          : Colors.transparent;
      textColor = showTajweedColors && tajweedRule != TajweedRuleType.none
          ? tajweedRule.color
          : AppColors.ink;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: border,
              width: checkStatus != WordCheckStatus.pending ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isHidden && checkStatus == WordCheckStatus.pending)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.visibility_off_rounded,
                      size: 16,
                      color: AppColors.inkMuted.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '••••',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 24,
                        letterSpacing: 1.5,
                        color: AppColors.inkMuted.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  uthmaniWord,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 31,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              if (hasMeaning && !isHidden)
                Container(
                  width: 18,
                  height: 2.5,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: checkStatus == WordCheckStatus.pending
                        ? AppColors.accentGold.withValues(alpha: 0.7)
                        : textColor.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
