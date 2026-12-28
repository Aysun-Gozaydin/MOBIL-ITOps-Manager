import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';

/// Çubuğun bir parçası; yığılmış çubukta iki tanedir.
typedef BarPart = ({num value, Color color});

/// Yatay çubuk grafiğin bir satırı.
class BarRow {
  const BarRow({
    required this.label,
    required this.value,
    required this.parts,
    required this.semanticLabel,
    this.detail,
    this.onTap,
  });

  final String label;

  /// Çubuğun sağında yazan değer.
  final String value;
  final List<BarPart> parts;

  /// Satırın altındaki açıklama; yığılmış çubukta parçaların sayıları.
  final String? detail;

  /// Ekran okuyucunun okuduğu cümle: "Dizüstü Bilgisayar, 55 cihaz".
  final String semanticLabel;

  /// Verilirse satır düğmedir.
  final VoidCallback? onTap;

  num get total => parts.fold(0, (sum, part) => sum + part.value);
}

/// Yatay çubuk grafik: solda ad, ortada çubuk, sağda değer. Yazılar normal metindir, `fl_chart`
/// yalnızca çubuğu çizer. Her satır kendi çubuğunu taşır, bu yüzden ad ile çubuk hep hizalıdır;
/// ortak ölçek için hepsinin üst sınırı aynıdır.
class BarRows extends StatelessWidget {
  const BarRows({super.key, required this.rows});

  final List<BarRow> rows;

  @override
  Widget build(BuildContext context) {
    final max = rows.fold<num>(0, (max, row) => math.max(max, row.total));
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    // Değer sütunu en uzun değer kadardır; çubuklar aynı yerde başlayıp biter.
    final valueWidth = rows.fold<double>(0, (width, row) {
      final painter = TextPainter(
        text: TextSpan(text: row.value, style: text.labelLarge),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final measured = painter.width.ceilToDouble();
      painter.dispose();
      return math.max(width, measured);
    });
    // Büyük yazıda ad ile değer üstte, çubuk altlarında durur.
    final isLarge = scaler.scale(1) > AppSizes.largeTextScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          Semantics(
            label: row.semanticLabel,
            button: row.onTap != null,
            onTap: row.onTap,
            excludeSemantics: true,
            child: InkWell(
              onTap: row.onTap,
              borderRadius: BorderRadius.circular(AppSizes.sm),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: row.onTap == null ? 0 : AppSizes.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
                  child: _row(context, row, max, valueWidth, isLarge),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    BarRow row,
    num max,
    double valueWidth,
    bool isLarge,
  ) {
    final theme = Theme.of(context);
    final name = Text(row.label, style: theme.textTheme.bodyMedium);
    final bar = _Bar(parts: row.parts, max: max);
    final value = SizedBox(
      width: valueWidth,
      child: Text(
        row.value,
        textAlign: TextAlign.end,
        style: theme.textTheme.labelLarge,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLarge) ...[
          Row(
            spacing: AppSizes.sm,
            children: [
              Expanded(child: name),
              value,
            ],
          ),
          bar,
        ] else
          Row(
            spacing: AppSizes.sm,
            children: [
              Expanded(flex: 4, child: name),
              Expanded(flex: 5, child: bar),
              value,
            ],
          ),
        if (row.detail != null)
          Text(
            row.detail!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.parts, required this.max});

  final List<BarPart> parts;
  final num max;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSizes.chartBar,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final filled = [
          for (final part in parts)
            if (part.value > 0) part,
        ];
        if (filled.isEmpty || max <= 0) return const SizedBox.shrink();
        // Parçaların arasındaki 2 dp boşluğun ölçekteki karşılığı.
        final gap = max * AppSizes.stroke / constraints.maxWidth;
        var start = 0.0;
        final rods = <BarChartRodData>[];
        for (final (index, part) in filled.indexed) {
          final end = start + part.value;
          rods.add(
            BarChartRodData(
              fromY: start,
              toY: end,
              width: AppSizes.chartBar,
              color: part.color,
              // Yalnızca değerin bittiği uç yuvarlaktır.
              borderRadius: index == filled.length - 1
                  ? const BorderRadius.vertical(
                      top: Radius.circular(AppSizes.xs),
                    )
                  : BorderRadius.zero,
            ),
          );
          start = end + gap;
        }
        return BarChart(
          BarChartData(
            // Dikey sütun sağa çevrilir: değer soldan sağa büyür.
            rotationQuarterTurns: 1,
            alignment: BarChartAlignment.center,
            minY: 0,
            maxY: max + gap * (parts.length - 1),
            barGroups: [
              BarChartGroupData(x: 0, groupVertically: true, barRods: rods),
            ],
            titlesData: const FlTitlesData(show: false),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barTouchData: const BarTouchData(enabled: false),
          ),
          duration: AppMotion.of(context, AppMotion.medium),
          curve: AppMotion.curve,
        );
      },
    ),
  );
}
