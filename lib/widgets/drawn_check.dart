import 'package:flutter/material.dart';

import '../core/app_motion.dart';
import '../core/app_theme.dart';

/// Çizilerek beliren onay işareti; başarı mesajının içinde durur.
class DrawnCheck extends StatelessWidget {
  const DrawnCheck({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.of(context, AppMotion.long),
      curve: AppMotion.curve,
      builder: (context, progress, _) => CustomPaint(
        size: const Size.square(AppSizes.xl),
        painter: CheckPainter(
          progress,
          Theme.of(context).colorScheme.inversePrimary,
        ),
      ),
    ),
  );
}

class CheckPainter extends CustomPainter {
  const CheckPainter(this.progress, this.color);

  /// 0: boş, 1: tamamı çizildi.
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final side = size.shortestSide;
    canvas.drawCircle(size.center(Offset.zero), side / 2 - 1, paint);
    final check = Path()
      ..moveTo(side * 0.28, side * 0.52)
      ..lineTo(side * 0.44, side * 0.67)
      ..lineTo(side * 0.72, side * 0.36);
    for (final metric in check.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(CheckPainter old) =>
      old.progress != progress || old.color != color;
}
