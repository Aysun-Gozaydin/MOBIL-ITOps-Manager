import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'pressable.dart';

/// Yuvarlak arama çubuğu. Yazı burada yazılmaz; dokununca arama ekranı açılır (FR-72).
class SearchPill extends StatelessWidget {
  const SearchPill({
    super.key,
    required this.hint,
    required this.onSearch,
    required this.onScan,
  });

  final String hint;
  final VoidCallback onSearch;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isLight = colors.brightness == Brightness.light;
    return Pressable(
      onTap: onSearch,
      color: isLight
          ? colors.surfaceContainerLowest
          : colors.surfaceContainerHighest,
      shadows: isLight ? AppShadows.search : const [],
      borderRadius: BorderRadius.circular(AppSizes.searchBar / 2),
      child: SizedBox(
        height: AppSizes.searchBar,
        child: Row(
          children: [
            const SizedBox(width: AppSizes.lg),
            Icon(AppIcons.search, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSizes.sm),
            Expanded(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            IconButton(
              tooltip: 'QR / barkod okut',
              color: colors.primary,
              onPressed: onScan,
              icon: const Icon(AppIcons.qrCodeScanner),
            ),
            const SizedBox(width: AppSizes.xs),
          ],
        ),
      ),
    );
  }
}
