import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Sekme sayfasının başlık çubuğu: geniş ekranda içerik ortalanınca ([CenteredContent]) başlık da
/// içeriğin sol kenarından başlar. Geri oku olan sayfalarda kullanılmaz.
class AlignedAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AlignedAppBar({
    super.key,
    required this.title,
    this.actions,
    this.contentWidth = AppSizes.maxListWidth,
  });

  final Widget title;
  final List<Widget>? actions;

  /// Sayfadaki içeriğin kenar boşluğu dahil en fazla genişliği.
  final double contentWidth;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available =
          constraints.maxWidth - MediaQuery.paddingOf(context).horizontal;
      final indent = math.max(0.0, (available - contentWidth) / 2);
      return AppBar(
        titleSpacing: AppSizes.screenPadding + indent,
        title: title,
        actions: actions,
      );
    },
  );
}
