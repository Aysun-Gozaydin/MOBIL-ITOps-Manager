import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../models/ticket_filters.dart';
import '../../../providers/ticket_list_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/filter_menu.dart';
import '../../../widgets/offline_filter_note.dart';

/// Arama ve filtreler (FR-29). Çalışan yalnızca kendi taleplerinde arar ve duruma göre süzer.
class TicketFilterBar extends StatelessWidget {
  const TicketFilterBar({
    super.key,
    required this.role,
    required this.searchController,
  });

  final UserRole role;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<TicketListProvider>();
    final filters = list.filters;
    final managesTickets = can(role, AppAction.ticketAssign);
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
            hint: 'Talep ara…',
            helper: managesTickets
                ? 'Başlık, #numara, açan kişi veya cihaz etiketi'
                : 'Başlık, #numara veya cihaz etiketi',
          ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                isEnabled: !list.isOffline,
                name: 'Durum',
                value: filters.status,
                options: TicketStatusFilter.values,
                labelOf: (status) => status.label,
                detailOf: (status) => status.scope,
                onChanged: list.setStatus,
              ),
              if (managesTickets) ...[
                FilterMenu(
                  isEnabled: !list.isOffline,
                  name: 'Öncelik',
                  value: filters.priority,
                  options: TicketPriorityFilter.values,
                  labelOf: (priority) => priority.label,
                  detailOf: (priority) => priority.scope,
                  onChanged: list.setPriority,
                ),
                FilterMenu(
                  isEnabled: !list.isOffline,
                  name: 'Atama',
                  value: filters.assignment,
                  options: [
                    // Yöneticiye talep atanamaz, onda hep boş çıkardı (iş kuralı 6).
                    if (canBeAssignedTickets(role)) TicketAssignmentFilter.mine,
                    TicketAssignmentFilter.unassigned,
                  ],
                  labelOf: (assignment) => assignment.label,
                  onChanged: list.setAssignment,
                ),
              ],
            ],
          ),
          if (list.isOffline)
            OfflineFilterNote(
              onReset: list.isOpeningView
                  ? null
                  : () {
                      searchController.clear();
                      list.applyFilters(const TicketFilters());
                    },
            ),
        ],
      ),
    );
  }
}
