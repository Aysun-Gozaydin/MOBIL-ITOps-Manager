import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../models/enums.dart';

/// Kaydın durumunu renk, ikon ve yazıyla gösteren etiket. Renk tek başına anlam taşımaz (docs/05).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  StatusChip.asset(AssetStatus status, {super.key})
    : label = status.label,
      tone = switch (status) {
        AssetStatus.available => StatusTone.positive,
        AssetStatus.assigned => StatusTone.active,
        AssetStatus.inMaintenance => StatusTone.warning,
        AssetStatus.faulty => StatusTone.danger,
        AssetStatus.retired => StatusTone.neutral,
      };

  final String label;
  final StatusTone tone;

  /// Renkleri ayırt edemeyen kullanıcı için her tonun ikonu farklıdır (NFR-10).
  static IconData iconOf(StatusTone tone) => switch (tone) {
    StatusTone.positive => Icons.check_circle_outline,
    StatusTone.active => Icons.timelapse,
    StatusTone.warning => Icons.warning_amber,
    StatusTone.danger => Icons.error_outline,
    StatusTone.neutral => Icons.do_not_disturb_on_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (background, foreground) = theme.extension<StatusColors>()!.of(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSizes.xs,
        children: [
          Icon(iconOf(tone), size: AppSizes.iconSmall, color: foreground),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
