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
    final badge = Container(
      width: AppSizes.badge,
      height: AppSizes.badge,
      decoration: BoxDecoration(
        color: palette.container,
        borderRadius: BorderRadius.circular(AppSizes.sm),
      ),
      child: Icon(icon, color: palette.onContainer),
    );
    return ExcludeSemantics(
      child: heroId == null
          ? badge
          : Hero(tag: '${module.name}-$heroId', child: badge),
    );
  }
}
