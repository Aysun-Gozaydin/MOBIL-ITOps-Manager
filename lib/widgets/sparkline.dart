import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Eksensiz mini çizgi grafik. Yalnızca backend'den gelen gerçek seriyle kullanılır (K17).
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.label,
    required this.color,
  });

  final List<int> values;

  /// Grafiğin ne gösterdiği; altında yazar.
  final String label;
  final Color color;

  /// Tek noktadan çizgi olmaz.
  static bool canDraw(List<int> values) => values.length >= 2;

  @override
  Widget build(BuildContext context) {
    if (!canDraw(values)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: ilk ${values.first}, son ${values.last}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.xs,
        children: [
          SizedBox(
            width: double.infinity,
            height: AppSizes.sparkline,
            child: CustomPaint(painter: _SparklinePainter(values, color)),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.values, this.color);

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = AppSizes.xs;
    final low = values.reduce((a, b) => a < b ? a : b);
    final range = values.reduce((a, b) => a > b ? a : b) - low;
    final step = (size.width - 2 * inset) / (values.length - 1);
    Offset point(int i) => Offset(
      inset + i * step,
      // Bütün değerler aynıysa ortada düz çizgi.
      range == 0
          ? size.height / 2
          : size.height -
                inset -
                (values[i] - low) / range * (size.height - 2 * inset),
    );

    final line = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(point(i).dx, point(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(point(values.length - 1).dx, size.height)
      ..lineTo(point(0).dx, size.height)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = color.withValues(alpha: 0.12))
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(
        point(values.length - 1),
        AppSizes.xs,
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.color != color;
}
