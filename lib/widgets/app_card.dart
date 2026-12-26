import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'pressable.dart';

/// Çerçevesiz kart: açık temada katmanlı yumuşak gölge, koyu temada daha açık yüzey (K16).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.color});

  final Widget child;
  final VoidCallback? onTap;

  /// Verilmezse kartın yüzey tonu.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      color: color ?? AppSurfaces.card(colors),
      shadows: colors.brightness == Brightness.light
          ? AppShadows.card
          : const [],
      child: child,
    );
  }
}
