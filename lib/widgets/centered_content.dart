import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Geniş ekranda içeriği en fazla [maxWidth] genişlikte ortalar (docs/05 "Responsive kurallar").
/// Telefonda (dar ekranda) içerik tam genişlik kalır.
class CenteredContent extends StatelessWidget {
  const CenteredContent({
    super.key,
    required this.child,
    this.maxWidth = AppSizes.maxListWidth,
    this.heightFactor,
  });

  final Widget child;
  final double maxWidth;

  /// 1 ise içeriğin boyu kadar yer kaplar; alt çubuklarda gerekir.
  final double? heightFactor;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: heightFactor,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
