import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../models/enums.dart';
import '../../models/maintenance.dart';
import '../../models/maintenance_filters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/maintenance_list_provider.dart';
import '../../repositories/maintenance_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/status_chip.dart';
import '../home/home_content.dart';
import 'widgets/maintenance_filter_bar.dart';

/// Ekran 14: Bakım listesi (FR-37). Yalnızca yönetici ve BT.
class MaintenanceListScreen extends StatelessWidget {
  const MaintenanceListScreen({super.key, this.initialFilter, this.assetId});

  /// Ana sayfa kartının istediği süzgeç (FR-12).
  final String? initialFilter;

  /// Cihaz detayından gelindiyse yalnızca o cihazın bakımları.
  final int? assetId;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => MaintenanceListProvider(
        repository: context.read<MaintenanceRepository>(),
        now: context.read<Clock>(),
        filters: MaintenanceFilters.initial(
          name: initialFilter,
          assetId: assetId,
        ),
      )..load(),
      child: _MaintenanceListView(role: role),
    );
  }
}

class _MaintenanceListView extends StatefulWidget {
  const _MaintenanceListView({required this.role});

  final UserRole role;

  @override
  State<_MaintenanceListView> createState() => _MaintenanceListViewState();
}

class _MaintenanceListViewState extends State<_MaintenanceListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(MaintenanceFilters filters) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _search.text = filters.query;
    context.read<MaintenanceListProvider>().applyFilters(filters);
  }

  void _clearFilters() {
    final previous = context.read<MaintenanceListProvider>().filters;
    _show(const MaintenanceFilters());
    showUndoMessage(
      context,
      'Filtreler temizlendi',
      onUndo: () {
        // Kullanıcı bu sırada listeden çıkmış olabilir.
        if (mounted) _show(previous);
      },
    );
  }

  void _openForm() {
    // Odak aramada kalırsa dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    // Tek cihazın listesinden açılan form o cihazla gelir.
    final assetId = context.read<MaintenanceListProvider>().filters.assetId;
    context.push(
      assetId == null
          ? AppRoutes.maintenanceNew
          : AppRoutes.maintenanceNewFor(assetId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = can(widget.role, AppAction.maintenanceCreate);
    final list = context.watch<MaintenanceListProvider>();
    return Scaffold(
      floatingActionButton: canCreate
          ? ModuleFab(
              module: AppModule.maintenance,
              icon: AppIcons.add,
              label: 'Bakım planla',
              onPressed: _openForm,
            )
          : null,
      appBar: AppBar(title: Text(AppSection.maintenance.label(widget.role))),
      body: PagedListView(
        list: list,
        module: AppModule.maintenance,
        scrollController: _scroll,
        hasFab: canCreate,
        filterBar: MaintenanceFilterBar(
          searchController: _search,
          role: widget.role,
        ),
        totalText: '${list.total} bakım',
        empty: _emptyInfo(list),
        itemBuilder: (item) =>
            _MaintenanceTile(key: ValueKey(item.id), item: item),
      ),
    );
  }

  EmptyListInfo _emptyInfo(MaintenanceListProvider list) {
    if (!list.isFiltered) {
      return EmptyListInfo(
        icon: AppIcons.build,
        message: 'Henüz bakım yok',
        hint: 'Planlanan bakımlar burada görünür.',
        action: can(widget.role, AppAction.maintenanceCreate)
            ? FilledButton.tonal(
                onPressed: _openForm,
                child: const Text('Bakım planla'),
              )
            : null,
      );
    }
    final filters = list.filters;
    final onlyStatus = filters.copyWith(status: () => null).isEmpty;
    return switch (filters.status) {
      MaintenanceStatusFilter.overdue when onlyStatus => const EmptyListInfo(
        icon: AppIcons.build,
        message: 'Geciken bakım yok',
        hint: 'Planlanan günü geçip başlatılmayan bakımlar burada görünür.',
      ),
      MaintenanceStatusFilter.upcoming when onlyStatus => const EmptyListInfo(
        icon: AppIcons.build,
        message: '30 gün içinde planlı bakım yok',
        hint: 'Daha sonraki bakımlar için durum filtresini değiştirin.',
      ),
      _ => EmptyListInfo(
        icon: AppIcons.build,
        illustration: IllustrationKind.noResults,
        message: 'Bu ölçütlere uyan bakım yok',
        hint: 'Aramayı kısaltın veya filtreleri kaldırın.',
        action: FilledButton.tonal(
          onPressed: _clearFilters,
          child: const Text('Filtreleri temizle'),
        ),
      ),
    };
  }
}

class _MaintenanceTile extends StatelessWidget {
  const _MaintenanceTile({super.key, required this.item});

  final MaintenanceItem item;

  @override
  Widget build(BuildContext context) => AppListRow(
    leading: ModuleBadge(
      module: AppModule.maintenance,
      icon: StatusChip.maintenanceIconOf(
        item.status,
        isOverdue: item.isOverdue,
      ),
      heroId: item.id,
    ),
    title: item.assetModel,
    details: '${item.assetTag} · ${item.type.label}',
    note:
        'Planlanan: ${formatDate(item.scheduledDate)} · '
        '${item.assigneeName ?? 'Atanmamış'}',
    trailing: StatusChip.maintenance(item.status, isOverdue: item.isOverdue),
    trailingBelowOnPhone: true,
    onTap: () {
      // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
      FocusManager.instance.primaryFocus?.unfocus();
      context.push(
        AppRoutes.maintenance(item.id),
        extra: item.isOverdue
            ? MaintenanceStatusFilter.overdue.name
            : item.status.name,
      );
    },
  );
}
