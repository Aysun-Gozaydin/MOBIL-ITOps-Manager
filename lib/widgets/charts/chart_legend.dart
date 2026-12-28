import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Grafikteki bir serinin adı ve rengi.
typedef ChartSeries = ({String name, Color color});

/// İki serili grafiğin açıklaması: renk kutusu ve ad.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.series});

  final List<ChartSeries> series;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSizes.lg,
    runSpacing: AppSizes.xs,
    children: [
      for (final (:name, :color) in series)
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSizes.sm,
          children: [
            Container(
              width: AppSizes.sm + AppSizes.xs,
              height: AppSizes.sm + AppSizes.xs,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppSizes.xs),
              ),
            ),
            Flexible(
              child: Text(name, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
    ],
  );
}
