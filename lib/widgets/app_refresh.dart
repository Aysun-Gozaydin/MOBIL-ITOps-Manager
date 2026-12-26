import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Aşağı çekip yenileme göstergesi, modül renginde (NFR-02).
class AppRefresh extends StatelessWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.module = AppModule.general,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(module);
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: palette.onAccent,
      backgroundColor: palette.accent,
      child: child,
    );
  }
}
