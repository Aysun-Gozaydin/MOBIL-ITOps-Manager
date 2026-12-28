import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import 'chart_legend.dart';

/// Bir ayın iki değeri ve yazıları.
typedef MonthColumn = ({
  /// Sütunun altında: "Ara".
  String label,

  /// Süren ayda adın altında: "(sürüyor)".
  String? note,

  /// Dokununca ve ekran okuyucuda: "Aralık 2026: 21 açılan, 9 çözülen".
  String description,
  int first,
  int second,
});

/// Aylık ikili sütun grafik. Aya dokununca değerleri altta yazar.
class MonthColumns extends StatefulWidget {
  const MonthColumns({super.key, required this.months, required this.series});

  final List<MonthColumn> months;

  /// Birinci ve ikinci serinin adı ve rengi.
  final List<ChartSeries> series;

  @override
  State<MonthColumns> createState() => _MonthColumnsState();
}

class _MonthColumnsState extends State<MonthColumns> {
  int? _selected;

  /// Eksende en çok dört aralık olsun: 1, 2, 5, 10, 20, 50...
  static int _step(int max) {
    for (var power = 1; ; power *= 10) {
      for (final step in [power, 2 * power, 5 * power]) {
        if (step * 4 >= max) return step;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final months = widget.months;
    final max = months.fold(
      1,
      (max, m) => math.max(max, math.max(m.first, m.second)),
    );
    final step = _step(max);
    final top = (max / step).ceil() * step;
    final small = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final axisWidth =
        MediaQuery.textScalerOf(context).scale(AppSizes.sm) * '$top'.length +
        AppSizes.sm;
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        ChartLegend(series: widget.series),
        Stack(
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: AppSizes.chartHeight,
                child: _chart(context, step, top, axisWidth, small),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: axisWidth),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, month) in months.indexed)
                    Expanded(child: _monthButton(index, month, small)),
                ],
              ),
            ),
          ],
        ),
        Text(
          selected == null
              ? 'Değerleri görmek için aya dokunun'
              : months[selected].description,
          style: selected == null ? small : theme.textTheme.labelLarge,
        ),
      ],
    );
  }

  /// Dokunma alanı ayın bütün sütunudur; kısa çubuğa isabet ettirmek gerekmez.
  Widget _monthButton(int index, MonthColumn month, TextStyle style) =>
      Semantics(
        button: true,
        selected: _selected == index,
        label: month.description,
        excludeSemantics: true,
        onTap: () => setState(() => _selected = index),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.sm),
          onTap: () => setState(() => _selected = index),
          child: Column(
            children: [
              const SizedBox(height: AppSizes.chartHeight + AppSizes.xs),
              Text(
                month.label,
                style: _selected == index
                    ? style.copyWith(fontWeight: FontWeight.w700)
                    : style,
              ),
              if (month.note != null)
                // Dar ekranda sütundan geniş olabilir; taşmak yerine küçülür.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(month.note!, style: style),
                ),
            ],
          ),
        ),
      );

  Widget _chart(
    BuildContext context,
    int step,
    int top,
    double axisWidth,
    TextStyle axisStyle,
  ) {
    BarChartRodData rod(int value, Color color) => BarChartRodData(
      toY: value.toDouble(),
      width: AppSizes.chartColumn,
      color: color,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSizes.xs),
      ),
    );
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        minY: 0,
        maxY: top.toDouble(),
        barGroups: [
          for (final (index, month) in widget.months.indexed)
            BarChartGroupData(
              x: index,
              barsSpace: AppSizes.stroke,
              barRods: [
                rod(month.first, widget.series[0].color),
                rod(month.second, widget.series[1].color),
              ],
            ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: step.toDouble(),
              reservedSize: axisWidth,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                // En üst ve en alt sayı grafiğin dışına taşmasın.
                fitInside: SideTitleFitInsideData.fromTitleMeta(
                  meta,
                  distanceFromEdge: 0,
                ),
                child: Text('${value.toInt()}', style: axisStyle),
              ),
            ),
          ),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: step.toDouble(),
          getDrawingHorizontalLine: (_) => FlLine(
            color: Theme.of(context).colorScheme.outlineVariant,
            strokeWidth: AppSizes.hairline,
          ),
        ),
        // Sıfır çizgisi.
        borderData: FlBorderData(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        barTouchData: const BarTouchData(enabled: false),
      ),
      duration: AppMotion.of(context, AppMotion.medium),
      curve: AppMotion.curve,
    );
  }
}
