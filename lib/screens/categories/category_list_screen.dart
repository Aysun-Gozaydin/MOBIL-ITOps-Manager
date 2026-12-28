import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_router.dart';
import '../../models/asset_category.dart';
import '../../providers/category_list_provider.dart';
import '../../repositories/category_repository.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';

/// Ekran 23: Kategori listesi (FR-55).
class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static String _details(AssetCategory category) => [
    '${category.assetCount} cihaz',
    switch (category.maintenanceIntervalDays) {
      final days? => '$days günde bir bakım',
      null => 'Periyodik bakım yok',
    },
  ].join(' · ');

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        CategoryListProvider(context.read<CategoryRepository>())..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Kategoriler')),
      floatingActionButton: ModuleFab(
        module: AppModule.management,
        icon: AppIcons.add,
        label: 'Kategori ekle',
        onPressed: () => context.push(AppRoutes.categoryNew),
      ),
      body: Consumer<CategoryListProvider>(
        builder: (context, list, _) => PagedListView(
          list: list,
          module: AppModule.management,
          scrollController: _scroll,
          hasFab: true,
          totalText: '${list.total} kategori · Emekli cihazlar dahildir',
          empty: const EmptyListInfo(
            icon: AppIcons.category,
            message: 'Henüz kategori yok',
            hint: 'Cihaz eklemek için önce kategori gerekir.',
          ),
          itemBuilder: (category) => AppListRow(
            key: ValueKey(category.id),
            leading: ModuleBadge(
              module: AppModule.management,
              icon: category.specType.icon,
            ),
            title: category.name,
            details: _details(category),
            onTap: () => context.push(AppRoutes.categoryEdit(category.id)),
          ),
        ),
      ),
    ),
  );
}
