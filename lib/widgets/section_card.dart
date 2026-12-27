import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import 'app_card.dart';

/// Detaydaki bir bölüm: başlıklı kart.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.module = AppModule.general,
    this.spacing = AppSizes.sm,
    this.footer,
  });

  final String title;
  final List<Widget> children;

  /// Başlığın solunda, modül renginde.
  final IconData? icon;
  final AppModule module;

  /// Satırların arası; form alanlarında daha geniştir.
  final double spacing;

  /// Kartın en altındaki işlem (`CardAction`); alt boşluğu kendisi taşır.
  final Widget? footer;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSizes.lg,
            AppSizes.lg,
            AppSizes.lg,
            footer == null ? AppSizes.lg : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing,
            children: [
              Row(
                spacing: AppSizes.sm,
                children: [
                  if (icon != null)
                    Icon(icon, color: context.moduleColors(module).accent),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ],
              ),
              ...children,
            ],
          ),
        ),
        ?footer,
      ],
    ),
  );
}
