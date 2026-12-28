import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum MascotMood {
  happy,
  encouraging,
  listening,
  celebrating,
}

class MascotBanner extends StatefulWidget {
  final String message;
  final MascotMood mood;
  final VoidCallback? onTap;

  const MascotBanner({
    super.key,
    required this.message,
    this.mood = MascotMood.happy,
    this.onTap,
  });

  @override
  State<MascotBanner> createState() => _MascotBannerState();
}

class _MascotBannerState extends State<MascotBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = switch (widget.mood) {
      MascotMood.celebrating => AppColors.accentGoldLight,
      MascotMood.listening => AppColors.secondaryLight,
      MascotMood.encouraging => AppColors.primaryLight,
      MascotMood.happy => AppColors.surface,
    };

    final borderColor = switch (widget.mood) {
      MascotMood.celebrating => AppColors.accentGold,
      MascotMood.listening => AppColors.secondary,
      MascotMood.encouraging => AppColors.primary.withValues(alpha: 0.35),
      MascotMood.happy => AppColors.border,
    };

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1.4),
        ),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final bob = math.sin(_controller.value * math.pi) * 3.5;
                return Transform.translate(
                  offset: Offset(0, -bob),
                  child: child,
                );
              },
              child: SizedBox(
                width: 60,
                height: 60,
                child: CustomPaint(
                  painter: _BadrCrescentPainter(mood: widget.mood),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'صديقك بدر',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (widget.mood == MascotMood.listening)
                        const Text(
                          'يستمع لك الآن...',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.message,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadrCrescentPainter extends CustomPainter {
  final MascotMood mood;
  _BadrCrescentPainter({required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;

    // Soft halo circle
    final haloPaint = Paint()
      ..color = mood == MascotMood.celebrating
          ? AppColors.accentGold.withValues(alpha: 0.25)
          : AppColors.primary.withValues(alpha: 0.12);
    canvas.drawCircle(center, radius * 1.12, haloPaint);

    // Warm crescent moon face
    final crescentPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final cutoutPath = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx - radius * 0.36, center.dy - radius * 0.18),
          radius: radius * 0.68,
        ),
      );

    final bodyPath = Path.combine(
      PathOperation.difference,
      crescentPath,
      cutoutPath,
    );

    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFFFDE7D), Color(0xFFE5A93C)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawPath(bodyPath, bodyPaint);

    // Tiny golden outline
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFC98B1E).withValues(alpha: 0.5);
    canvas.drawPath(bodyPath, outlinePaint);

    // Cute sparkling star near crescent tip
    _drawStar(
      canvas,
      Offset(center.dx - radius * 0.42, center.dy - radius * 0.48),
      radius * 0.22,
      mood == MascotMood.listening ? AppColors.secondary : AppColors.primary,
    );

    // Friendly face positioned on the thicker lower-right arc
    final eyePaint = Paint()
      ..color = const Color(0xFF4A3214)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fx = center.dx + radius * 0.32;
    final fy = center.dy + radius * 0.10;

    if (mood == MascotMood.celebrating) {
      // Happy arched eyes
      canvas.drawArc(
        Rect.fromCenter(center: Offset(fx - 5, fy - 2), width: 6, height: 5),
        math.pi,
        math.pi,
        false,
        eyePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(fx + 5, fy - 2), width: 6, height: 5),
        math.pi,
        math.pi,
        false,
        eyePaint,
      );
    } else {
      final dotPaint = Paint()..color = const Color(0xFF4A3214);
      canvas.drawCircle(Offset(fx - 5, fy - 2), 2.1, dotPaint);
      canvas.drawCircle(Offset(fx + 5, fy - 2), 2.1, dotPaint);
    }

    // Rosy cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFF28B82).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(fx - 8.5, fy + 3), 2.8, cheekPaint);
    canvas.drawCircle(Offset(fx + 8.5, fy + 3), 2.8, cheekPaint);

    // Smile
    canvas.drawArc(
      Rect.fromCenter(center: Offset(fx, fy + 3.5), width: 10, height: 7),
      0.15,
      math.pi - 0.3,
      false,
      eyePaint,
    );
  }

  void _drawStar(Canvas canvas, Offset center, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final angle = (i * math.pi / 2) - math.pi / 2;
      final nextAngle = angle + math.pi / 4;
      final outer = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      final inner = Offset(
        center.dx + math.cos(nextAngle) * r * 0.38,
        center.dy + math.sin(nextAngle) * r * 0.38,
      );
      if (i == 0) {
        path.moveTo(outer.dx, outer.dy);
      } else {
        path.lineTo(outer.dx, outer.dy);
      }
      path.lineTo(inner.dx, inner.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _BadrCrescentPainter oldDelegate) =>
      oldDelegate.mood != mood;
}
