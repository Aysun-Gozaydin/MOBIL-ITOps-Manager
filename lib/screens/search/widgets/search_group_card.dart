import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/view_status.dart';
import '../../../core/app_exception.dart';
import '../../../providers/search_provider.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/skeleton.dart';

/// Genel aramada bir kayıt türü: toplam, ilk kayıtlar ve "Tümünü gör" (FR-71).
/// Hatası yalnızca bu kartı etkiler.
class SearchGroupCard<T> extends StatelessWidget {
  const SearchGroupCard({
    super.key,
    required this.name,
    required this.icon,
    required this.module,
    required this.group,
    required this.onRetry,
    required this.onSeeAll,
    required this.itemBuilder,
  });

  final String name;
  final IconData icon;
  final AppModule module;
  final SearchGroup<T> group;
  final VoidCallback onRetry;
  final VoidCallback onSeeAll;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) => switch (group.status) {
    ViewStatus.loading => SectionCard(
      title: name,
      icon: icon,
      module: module,
      children: const [
        AppSkeleton(
          child: Column(
            spacing: AppSizes.sm,
            children: [
              SkeletonBox(widthFactor: 0.7),
              SkeletonBox(widthFactor: 0.4),
            ],
          ),
        ),
      ],
    ),
    ViewStatus.error => SectionCard(
      title: name,
      icon: icon,
      module: module,
      footer: CardAction(
        label: 'Tekrar dene',
        icon: AppIcons.refresh,
        iconAlignment: IconAlignment.start,
        onPressed: onRetry,
      ),
      children: [Text(group.error?.message ?? AppErrorMessages.server)],
    ),
    ViewStatus.data || ViewStatus.empty => SectionCard(
      title: '$name · ${group.total}',
      icon: icon,
      module: module,
      footer: Column(
        children: [
          const SizedBox(height: AppSizes.sm),
          NarrowRows(
            child: Column(children: [...group.items.map(itemBuilder)]),
          ),
          if (group.total > group.items.length)
            CardAction(
              label: 'Tümünü gör',
              icon: AppIcons.chevronRight,
              onPressed: onSeeAll,
            )
          else
            const SizedBox(height: AppSizes.sm),
        ],
      ),
      children: const [],
    ),
  };
}
