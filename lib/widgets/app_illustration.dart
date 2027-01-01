import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'illustration_painter.dart';

export 'illustration_painter.dart';

/// İnce çizgili çizimler; hepsi kodla çizilir, dışarıdan görsel kullanılmaz (K21). Boş durum ve sonuçsuz
/// arama çizim yerine modül renginde daire içinde büyük ikondur.
/// Bilgi taşımaz, ekran okuyucu atlar.
class AppIllustration extends StatelessWidget {
  const AppIllustration({
    super.key,
    required this.kind,
    this.icon,
    this.module = AppModule.general,
    this.isError = false,
    this.size = AppSizes.illustration,
  });

  final IllustrationKind kind;

  /// Yalnızca [IllustrationKind.empty] ve [IllustrationKind.noResults] için.
  final IconData? icon;
  final AppModule module;
  final bool isError;
  final double size;

  /// Şekillerin içi: nötr, düşük doygunluklu yüzey tonu.
  static Color fillOf(ColorScheme colors) => AppSurfaces.card(colors);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isProblem =
        isError ||
        kind == IllustrationKind.error ||
        kind == IllustrationKind.offline;
    final accent = isProblem
        ? colors.error
        : context.moduleColors(module).accent;

    if (!isError &&
        (kind == IllustrationKind.empty ||
            kind == IllustrationKind.noResults)) {
      return ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: _EmptyIcon(
              icon: icon ?? AppIcons.inbox,
              palette: context.moduleColors(module),
              showSearch: kind == IllustrationKind.noResults,
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: IllustrationPainter(
            kind: kind,
            line: colors.onSurfaceVariant,
            accent: accent,
            fill: fillOf(colors),
          ),
          child: kind == IllustrationKind.empty
              ? Center(
                  child: Icon(
                    icon ?? AppIcons.inbox,
                    size: AppSizes.xxxl,
                    color: accent,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _EmptyIcon extends StatelessWidget {
  const _EmptyIcon({
    required this.icon,
    required this.palette,
    required this.showSearch,
  });

  final IconData icon;
  final ModulePalette palette;
  final bool showSearch;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        width: AppSizes.emptyCircle,
        height: AppSizes.emptyCircle,
        decoration: BoxDecoration(
          color: palette.container,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: AppSizes.emptyIcon, color: palette.onContainer),
      ),
      if (showSearch)
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: AppSizes.badge,
            height: AppSizes.badge,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: AppSizes.xs,
              ),
            ),
            child: Icon(
              AppIcons.search,
              size: AppSizes.iconSmall,
              color: palette.onAccent,
            ),
          ),
        ),
    ],
  );
}
