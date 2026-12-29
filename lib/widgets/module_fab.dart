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

  /// Null ise düğme gri durur ve basılmaz (internet yokken, FR-63).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(module);
    final colors = Theme.of(context).colorScheme;
    final isEnabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        boxShadow: isEnabled ? AppShadows.high : null,
      ),
      child: FloatingActionButton.extended(
        // Varsayılan etiket bütün sekmelerde aynıdır; iki sekmede FAB olunca detay açılırken hata verir.
        heroTag: 'fab-${module.name}',
        // Pasifken gri ve gölgesiz, ama yazısı okunur (NFR-11). Opak: altından kayan satır görünmez.
        backgroundColor: isEnabled
            ? palette.accent
            : colors.surfaceContainerHighest,
        foregroundColor: isEnabled ? palette.onAccent : colors.onSurfaceVariant,
        tooltip: isEnabled ? null : 'İnternet yokken kullanılamaz',
        elevation: 0,
        highlightElevation: 0,
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
