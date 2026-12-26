import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/app_theme.dart';

/// Detaydaki etiket-değer satırı. Sesli okumada ikisi tek cümle olarak okunur.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;

  /// Verilirse satır ilgili kaydı açar ve sağında ok görünür.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Row(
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
              if (onTap != null)
                const Icon(AppIcons.chevronRight, size: AppSizes.iconSmall),
            ],
          ),
        ),
      ],
    );
    return MergeSemantics(
      child: onTap == null
          ? row
          : InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTouchTarget,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: row,
                ),
              ),
            ),
    );
  }
}
