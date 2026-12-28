import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class WeeklyPracticeChart extends StatelessWidget {
  final Map<String, int> dailyMinutes;
  final int goalMinutes;

  const WeeklyPracticeChart({
    super.key,
    required this.dailyMinutes,
    required this.goalMinutes,
  });

  static const List<String> _dayLabels = [
    'ن',
    'ث',
    'ر',
    'خ',
    'ج',
    'س',
    'ح',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final values = <int>[];
    final labels = <String>[];

    for (var i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      values.add(dailyMinutes[key] ?? 0);
      labels.add(_dayLabels[d.weekday - 1]);
    }

    final maxVal = math.max(goalMinutes, values.reduce(math.max));

    return SizedBox(
      height: 150,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarChartPainter(
          values: values,
          labels: labels,
          maxVal: maxVal == 0 ? 10 : maxVal,
          goalMinutes: goalMinutes,
        ),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<int> values;
  final List<String> labels;
  final int maxVal;
  final int goalMinutes;

  _BarChartPainter({
    required this.values,
    required this.labels,
    required this.maxVal,
    required this.goalMinutes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottomSpace = 28.0;
    const topSpace = 22.0;
    final chartHeight = size.height - bottomSpace - topSpace;
    final barSlotWidth = size.width / values.length;
    final barWidth = math.min(28.0, barSlotWidth * 0.55);

    // Goal dashed line
    final goalY = topSpace + chartHeight * (1 - (goalMinutes / maxVal).clamp(0.0, 1.0));
    final goalPaint = Paint()
      ..color = AppColors.accentGold.withValues(alpha: 0.7)
      ..strokeWidth = 1.3;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, goalY), Offset(x + 5, goalY), goalPaint);
    }

    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final ratio = (v / maxVal).clamp(0.0, 1.0);
      final h = math.max(6.0, ratio * chartHeight);
      final cx = barSlotWidth * i + barSlotWidth / 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          cx - barWidth / 2,
          topSpace + chartHeight - h,
          barWidth,
          h,
        ),
        const Radius.circular(8),
      );

      final barPaint = Paint()
        ..color = v >= goalMinutes
            ? AppColors.primary
            : (v > 0 ? AppColors.secondary : AppColors.surfaceSoft);
      canvas.drawRRect(rect, barPaint);

      // Value above bar
      if (v > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '$v',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.inkMuted,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(
          canvas,
          Offset(cx - tp.width / 2, topSpace + chartHeight - h - 17),
        );
      }

      // Day label below
      final lp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12.5,
            fontWeight: i == values.length - 1 ? FontWeight.w700 : FontWeight.w500,
            color: i == values.length - 1 ? AppColors.primary : AppColors.inkMuted,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      lp.paint(canvas, Offset(cx - lp.width / 2, size.height - 20));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.goalMinutes != goalMinutes;
}
