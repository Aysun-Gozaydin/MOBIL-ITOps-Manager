import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Modül gradyanı üzerinde başlık kartı. Yazı büyütülünce kart uzar, metin taşmaz.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.module = AppModule.general,
  });

  final String title;
  final String? subtitle;

  /// Avatar veya rozet.
  final Widget? leading;
  final Widget? trailing;
  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const color = ModulePalette.onGradient;
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.moduleColors(module).gradient,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radius),
        boxShadow: AppShadows.low,
      ),
      child: Row(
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
    );
  }
}
