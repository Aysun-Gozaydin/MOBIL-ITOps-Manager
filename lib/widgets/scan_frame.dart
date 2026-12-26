import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Kamera görüntüsünün ortasındaki dört köşeli okutma çerçevesi. Bilgi taşımaz.
class ScanFrame extends StatelessWidget {
  const ScanFrame({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.6,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _FramePainter(
                line: ModulePalette.onGradient,
                outline: Theme.of(context).colorScheme.scrim
                    .withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FramePainter extends CustomPainter {
  const _FramePainter({required this.line, required this.outline});

  final Color line;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    const arm = AppSizes.xxl;
    const corner = Radius.circular(AppSizes.radius);
    final path = Path();
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (size.width, 0.0, -1.0, 1.0),
      (size.width, size.height, -1.0, -1.0),
      (0.0, size.height, 1.0, -1.0),
    ]) {
      path
        ..moveTo(x, y + dy * arm)
        ..lineTo(x, y + dy * corner.y)
        ..quadraticBezierTo(x, y, x + dx * corner.x, y)
        ..lineTo(x + dx * arm, y);
    }
    // Koyu dış çizgi, beyaz çerçeveyi açık renkli görüntüde de belirgin tutar.
    for (final (color, width) in [
      (outline, 3 * AppSizes.stroke),
      (line, 2 * AppSizes.stroke),
    ]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.line != line || old.outline != outline;
}
