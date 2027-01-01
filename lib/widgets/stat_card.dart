import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'animated_count.dart';
import 'app_card.dart';
import 'module_badge.dart';
import 'sparkline.dart';

/// İstatistik kartı: modül renginde ikon, sayı, başlık; altta mini grafik ya da
/// kısa açıklama. Kartın tamamı düğmedir; sağ alttaki ok bunu gösterir.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.module,
    required this.icon,
    required this.count,
    required this.title,
    required this.onTap,
    required this.openLabel,
    this.tone,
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

  /// Ekran okuyucunun okuduğu işlem: "Arızalı cihazların listesini aç".
  final String openLabel;

  /// Bir durumu sayan kartta ikon kutusu durum etiketinin rengindedir; yoksa modül renginde.
  final StatusTone? tone;

  /// Mini grafik yokken görünen kısa açıklama.
  final String? note;

  /// Sorun bildiren kart; yalnızca sayı 0'dan büyükse uyarı rengi alır.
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
    final (Color, Color) iconColors;
    if (tone != null) {
      // Durum etiketinin iki rengi yer değiştirir: koyu dolgu, açık ikon.
      final (soft, strong) = theme.extension<StatusColors>()!.of(tone!);
      iconColors = (strong, soft);
    } else {
      iconColors = highlighted
          ? (colors.error, colors.onError)
          : palette.filled;
    }

    return MergeSemantics(
      child: AppCard(
        color: palette.tint(AppSurfaces.card(colors), colors.brightness),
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
                  IconBox(icon: icon, colors: iconColors, isLarge: true),
                  const SizedBox(height: AppSizes.lg),
                  AnimatedCount(
                    value: count,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: highlighted ? colors.error : null,
                    ),
                  ),
                  Text(title, style: theme.textTheme.titleSmall),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSizes.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSizes.sm,
                  children: [
                    Expanded(
                      child: Sparkline.canDraw(trend)
                          ? Sparkline(
                              values: trend,
                              label: trendLabel,
                              color: palette.accent,
                            )
                          : Text(
                              note ?? '',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                    ),
                    Icon(
                      AppIcons.chevronRight,
                      size: AppSizes.iconSmall,
                      color: colors.onSurfaceVariant,
                      semanticLabel: openLabel,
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
