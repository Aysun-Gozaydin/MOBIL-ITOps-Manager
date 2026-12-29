import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_list_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/filter_menu.dart';
import '../../../widgets/offline_filter_note.dart';

/// Arama kutusu ile durum ve kategori filtresi (FR-15).
class AssetFilterBar extends StatelessWidget {
  const AssetFilterBar({super.key, required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssetListProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSizes.sm,
        AppSizes.screenPadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          AppSearchBar.field(
            isEnabled: !list.isOffline,
            controller: searchController,
            onChanged: list.setQuery,
            hint: 'Cihaz ara…',
            helper: 'Etiket, marka, model, seri no veya sahibi',
          ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                isEnabled: !list.isOffline,
                name: 'Durum',
                value: list.statusFilter,
                options: AssetStatus.values,
                labelOf: (status) => status.label,
                onChanged: list.setStatusFilter,
              ),
              if (list.categories.isNotEmpty)
                FilterMenu(
                  isEnabled: !list.isOffline,
                  name: 'Kategori',
                  value: list.categoryFilter,
                  options: list.categories,
                  labelOf: (category) => category.name,
                  onChanged: list.setCategoryFilter,
                ),
            ],
          ),
          if (list.isOffline)
            OfflineFilterNote(
              onReset: list.isOpeningView
                  ? null
                  : () {
                      searchController.clear();
                      list.clearFilters();
                    },
            ),
        ],
      ),
    );
  }
}
