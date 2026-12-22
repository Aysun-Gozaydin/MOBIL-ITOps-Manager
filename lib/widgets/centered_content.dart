import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Geniş ekranda içeriği en fazla [maxWidth] genişlikte ortalar (docs/05 "Responsive kurallar").
/// Telefonda (dar ekranda) içerik tam genişlik kalır.
class CenteredContent extends StatelessWidget {
  const CenteredContent({
    super.key,
    required this.child,
    this.maxWidth = AppSizes.maxListWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
