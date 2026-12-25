import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

/// Ana sayfadaki bir sayı: ikon, sayı, başlık. Kartın tamamı dokunulabilir (FR-12).
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.icon,
    required this.count,
    required this.title,
    required this.onTap,
    this.note,
    this.isAlert = false,
  });

  final IconData icon;
  final int count;
  final String title;
  final VoidCallback onTap;
  final String? note;

  /// Sorun bildiren kart; yalnızca sayı 0'dan büyükse vurgulanır.
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final highlighted = isAlert && count > 0;
    final foreground = highlighted ? colors.onErrorContainer : colors.onSurface;

    return MergeSemantics(
      child: Card(
        color: highlighted ? colors.errorContainer : null,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.xs,
              children: [
                Icon(icon, color: highlighted ? foreground : colors.primary),
                Text(
                  '$count',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: foreground,
                  ),
                ),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                  ),
                ),
                if (note != null)
                  Text(
                    note!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: highlighted ? foreground : colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartları genişliğe göre 2, 3 veya 4 sütuna dizer (docs/05).
/// Satır yüksekliği içerikten gelir; yazı büyütülünce kart uzar, metin taşmaz.
class SummaryCardGrid extends StatelessWidget {
  const SummaryCardGrid({super.key, required this.cards});

  final List<SummaryCard> cards;

  @override
  Widget build(BuildContext context) {
    final columns = AppSizes.cardColumns(MediaQuery.sizeOf(context).width);
    return Column(
      spacing: AppSizes.md,
      children: [
        for (var start = 0; start < cards.length; start += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.md,
              children: [
                for (var i = start; i < start + columns; i++)
                  Expanded(
                    child: i < cards.length ? cards[i] : const SizedBox(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
