import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/skeleton.dart';
import '../../../widgets/stat_card.dart';

/// Kartları genişliğe göre 2, 3 veya 4 sütuna dizer (docs/05).
/// Satır yüksekliği içerikten gelir; yazı büyütülünce kart uzar, metin taşmaz.
class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.cards});

  final List<StatCard> cards;

  @override
  Widget build(BuildContext context) => _Grid(children: cards);
}

/// Kartlar yüklenirken aynı düzende iskelet.
class StatCardGridSkeleton extends StatelessWidget {
  const StatCardGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: _Grid(
      children: [
        SkeletonBox(height: AppSizes.statCard),
        SkeletonBox(height: AppSizes.statCard),
        SkeletonBox(height: AppSizes.statCard),
        SkeletonBox(height: AppSizes.statCard),
      ],
    ),
  );
}

class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = AppSizes.cardColumns(MediaQuery.sizeOf(context).width);
    return Column(
      spacing: AppSizes.lg,
      children: [
        for (var start = 0; start < children.length; start += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.lg,
              children: [
                // Son satırda kalan kartlar satırı doldurur, yanlarında boşluk kalmaz.
                for (final child in children.skip(start).take(columns))
                  Expanded(child: child),
              ],
            ),
          ),
      ],
    );
  }
}
