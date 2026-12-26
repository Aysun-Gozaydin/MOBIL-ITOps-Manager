import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../models/enums.dart';

/// Kaydın durumunu renk ve yazıyla gösteren etiket. Renk tek başına anlam taşımaz (docs/05).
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
        borderRadius: BorderRadius.circular(AppSizes.sm),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
