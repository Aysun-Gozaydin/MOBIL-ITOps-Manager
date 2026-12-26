import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Uygulamanın kodla çizilen işareti: birbirine bağlı cihazlar. Yanında ad yazar, okuyucu atlar.
class AppMark extends StatelessWidget {
  const AppMark({super.key, required this.color, this.size = AppSizes.mark});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _MarkPainter(color)),
  );
}

/// Şekil 48 birimlik alanda tanımlıdır.
class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const center = Offset(24, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 2, 44, 44),
        const Radius.circular(AppSizes.sm + AppSizes.xs),
      ),
      line,
    );
    for (final node in const [Offset(24, 12), Offset(13, 33), Offset(35, 33)]) {
      final way = (node - center) / (node - center).distance;
      canvas
        ..drawLine(center + way * 5, node - way * 3, line)
        ..drawCircle(node, 3, line);
    }
    canvas.drawCircle(center, 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}
