import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/app_theme.dart';

/// Detaydaki etiket-değer satırı. Sesli okumada ikisi tek cümle olarak okunur.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.hasLink = false,
  });

  final String label;
  final String value;

  /// Sağında ok görünür; dokunma alanını satırı kullanan ekran koyar.
  final bool hasLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: AppSizes.sm,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
                if (hasLink)
                  const Icon(AppIcons.chevronRight, size: AppSizes.iconSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
