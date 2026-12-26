import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Modül gradyanı ve sağ üstünde hafif ışık üzerinde başlık kartı. Yazı büyütülünce kart uzar, metin taşmaz.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.footer,
    this.bottomInset = 0,
    this.module = AppModule.general,
  });

  final String title;
  final String? subtitle;

  /// Avatar veya rozet.
  final Widget? leading;
  final Widget? trailing;

  /// Başlığın altında, kart genişliğinde satır.
  final Widget? footer;

  /// Karta alttan binen parça için bırakılan boşluk.
  final double bottomInset;
  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const color = ModulePalette.onGradient;
    return GradientSurface(
      module: module,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg)
            .copyWith(bottom: AppSizes.lg + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.lg,
          children: [
            Row(
              spacing: AppSizes.lg,
              children: [
                ?leading,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSizes.xs,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: text.titleLarge?.copyWith(color: color),
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: text.bodyMedium?.copyWith(color: color),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// Modül gradyanı, gölgesi ve sağ üstteki hafif ışık.
/// Işık en çok %8 beyazdır; yazı kontrastı bununla ölçüldü (docs/05).
class GradientSurface extends StatelessWidget {
  const GradientSurface({
    super.key,
    required this.child,
    this.module = AppModule.general,
  });

  final Widget child;
  final AppModule module;

  static final _light = RadialGradient(
    center: Alignment.topRight,
    radius: 1.2,
    colors: [
      ModulePalette.onGradient.withValues(alpha: 0.08),
      ModulePalette.onGradient.withValues(alpha: 0),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.moduleColors(module).gradient,
        ),
        borderRadius: radius,
        boxShadow: AppShadows.low,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, gradient: _light),
        child: child,
      ),
    );
  }
}
