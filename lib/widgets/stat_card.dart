import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'animated_count.dart';
import 'app_card.dart';
import 'module_badge.dart';
import 'sparkline.dart';

/// İstatistik kartı: modül renginde ikon, sayı, başlık; altta mini grafik ya da
/// kısa açıklama ve "Listeyi gör ›". Kartın tamamı aynı listeyi açar.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.module,
    required this.icon,
    required this.count,
    required this.title,
    required this.onTap,
    this.note,
    this.isAlert = false,
    this.trend = const [],
    this.trendLabel = '',
  });

  final AppModule module;
  final IconData icon;
  final int count;
  final String title;
  final VoidCallback onTap;

  /// Mini grafik yokken görünen kısa açıklama.
  final String? note;

  /// Sorun bildiren kart; yalnızca sayı 0'dan büyükse uyarı ikonu ve rengi alır.
  final bool isAlert;

  /// Backend'den gelen gerçek zaman serisi; yoksa boş bırakılır.
  final List<int> trend;
  final String trendLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = context.moduleColors(module);
    final highlighted = isAlert && count > 0;

    return MergeSemantics(
      child: AppCard(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.lg),
          // Yan yana kartlar aynı boya uzayınca alt kısım tabana oturur.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBox(
                        icon: icon,
                        colors: highlighted
                            ? (colors.errorContainer, colors.onErrorContainer)
                            : (palette.container, palette.onContainer),
                      ),
                      if (highlighted)
                        Icon(AppIcons.error, color: colors.error),
                    ],
                  ),
                  const SizedBox(height: AppSizes.lg),
                  AnimatedCount(
                    value: count,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: highlighted ? colors.error : null,
                    ),
                  ),
                  Text(title, style: theme.textTheme.titleSmall),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSizes.sm),
                child: Sparkline.canDraw(trend)
                    ? Sparkline(
                        values: trend,
                        label: trendLabel,
                        color: palette.accent,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSizes.xs,
                        children: [
                          if (note != null)
                            Text(
                              note!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          Text(
                            'Listeyi gör ›',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: palette.accent,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
