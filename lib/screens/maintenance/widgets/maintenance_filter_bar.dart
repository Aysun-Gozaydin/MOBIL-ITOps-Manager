import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/maintenance_rules.dart';
import '../../../models/enums.dart';
import '../../../models/maintenance_filters.dart';
import '../../../providers/maintenance_list_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/filter_menu.dart';
import '../../../widgets/offline_filter_note.dart';

/// Arama ve süzgeçler (FR-37).
class MaintenanceFilterBar extends StatelessWidget {
  const MaintenanceFilterBar({
    super.key,
    required this.searchController,
    required this.role,
  });

  final TextEditingController searchController;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<MaintenanceListProvider>();
    final filters = list.filters;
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
            hint: 'Bakım ara…',
            // Backend cihazın modelinde ve sorumlunun adında aramaz.
            helper: 'Etiket, açıklama veya servis',
          ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              if (filters.assetId != null)
                InputChip(
                  label: const Text('Yalnızca bu cihaz'),
                  selected: true,
                  showCheckmark: false,
                  isEnabled: !list.isOffline,
                  onDeleted: list.isOffline ? null : list.clearAsset,
                  deleteButtonTooltipMessage: 'Cihaz filtresini kaldır',
                ),
              FilterMenu(
                isEnabled: !list.isOffline,
                name: 'Durum',
                value: filters.status,
                options: MaintenanceStatusFilter.values,
                labelOf: (status) => status.label,
                detailOf: (status) => status.scope,
                onChanged: list.setStatus,
              ),
              FilterMenu(
                isEnabled: !list.isOffline,
                name: 'Tür',
                value: filters.type,
                options: MaintenanceType.values,
                labelOf: (type) => type.label,
                onChanged: list.setType,
              ),
              // Bakım atanamayan rolde bu liste hep boş olurdu.
              if (canBeAssignedMaintenance(role))
                FilterMenu(
                  isEnabled: !list.isOffline,
                  name: 'Kişi',
                  value: filters.mine ? true : null,
                  options: const [true],
                  labelOf: (_) => 'Bana atanan',
                  onChanged: (mine) => list.setMine(mine ?? false),
                ),
            ],
          ),
          if (list.isOffline)
            OfflineFilterNote(
              onReset: list.isOpeningView
                  ? null
                  : () {
                      searchController.clear();
                      list.applyFilters(MaintenanceFilters.initial());
                    },
            ),
        ],
      ),
    );
  }
}
