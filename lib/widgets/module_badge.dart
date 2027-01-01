import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Modül renginde ikonlu kare. Liste satırında ve detay başlığında aynı parçadır.
class ModuleBadge extends StatelessWidget {
  const ModuleBadge({
    super.key,
    required this.module,
    required this.icon,
    this.heroId,
  });

  final AppModule module;
  final IconData icon;

  /// Verilirse rozet listeden detaya Hero ile taşınır. Etiket modül adını içerir;
  /// sekmeler aynı anda bellekte durduğu için iki modülde aynı etiket olmamalıdır.
  final int? heroId;

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(module);
    return IconBox(
      icon: icon,
      colors: (palette.container, palette.onContainer),
      heroTag: heroId == null ? null : '${module.name}-$heroId',
    );
  }
}

/// Cihazın listedeki ve detaydaki ikon kutusunu eşleştirir.
String assetHeroTag(int id) => '${AppModule.assets.name}-$id';

/// Renkli kare içinde ikon. Yanındaki yazı aynı bilgiyi verir, ekran okuyucu atlar.
class IconBox extends StatelessWidget {
  const IconBox({
    super.key,
    required this.icon,
    required this.colors,
    this.heroTag,
    this.isLarge = false,
  });

  final IconData icon;

  /// (zemin, ikon)
  final (Color, Color) colors;
  final String? heroTag;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colors;
    final side = isLarge ? AppSizes.badgeLarge : AppSizes.badge;
    final box = Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.sm),
      ),
      child: Icon(icon, color: foreground),
    );
    return ExcludeSemantics(
      child: heroTag == null ? box : Hero(tag: heroTag!, child: box),
    );
  }
}

/// Seçilemeyen satırın renkli ikonunu, pasif yazıyla aynı ölçüde soluklaştırır.
class DisabledFade extends StatelessWidget {
  const DisabledFade({
    super.key,
    required this.isDisabled,
    required this.child,
  });

  final bool isDisabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => isDisabled
      ? Opacity(opacity: AppSizes.disabledOpacity, child: child)
      : child;
}
