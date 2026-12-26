import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Listenin birincil işlemi, modül renginde.
class ModuleFab extends StatelessWidget {
  const ModuleFab({
    super.key,
    required this.module,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final AppModule module;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(module);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        boxShadow: AppShadows.high,
      ),
      child: FloatingActionButton.extended(
        // Varsayılan etiket bütün sekmelerde aynıdır; iki sekmede FAB olunca detay açılırken hata verir.
        heroTag: 'fab-${module.name}',
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        elevation: 0,
        highlightElevation: 0,
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
