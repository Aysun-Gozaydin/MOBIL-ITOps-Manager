import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'illustration_painter.dart';

export 'illustration_painter.dart';

/// İnce çizgili çizimler; hepsi kodla çizilir, dışarıdan görsel kullanılmaz (K21).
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

  /// Yalnızca [IllustrationKind.empty] çiziminde kullanılır.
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
