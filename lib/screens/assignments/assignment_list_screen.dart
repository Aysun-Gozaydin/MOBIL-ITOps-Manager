import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../models/assignment.dart';
import '../../models/assignment_filters.dart';
import '../../models/user.dart';
import '../../providers/assignment_list_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/status_chip.dart';
import 'widgets/assignment_filter_bar.dart';

/// Ekran 8: Zimmet listesi. Yönetici ve BT bütün zimmetleri, çalışan kendi zimmetlerini görür
/// (FR-22, FR-23).
class AssignmentListScreen extends StatelessWidget {
  const AssignmentListScreen({super.key, this.initialFilter});

  /// Ana sayfa kartının istediği filtre (FR-12). Liste her seferinde yeniden açıldığı için
  /// adresle taşınabilir; sekmedeki listelerde olduğu gibi ayrı bir istek nesnesi gerekmez.
  final String? initialFilter;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((a) => a.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => AssignmentListProvider(
        repository: context.read<AssignmentRepository>(),
        user: user,
        initialFilter: initialFilter,
      )..load(),
      child: _AssignmentListView(user: user),
    );
  }
}

class _AssignmentListView extends StatefulWidget {
  const _AssignmentListView({required this.user});

  final User user;

  @override
  State<_AssignmentListView> createState() => _AssignmentListViewState();
}

class _AssignmentListViewState extends State<_AssignmentListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(AssignmentFilters filters) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _search.text = filters.query;
    context.read<AssignmentListProvider>().applyFilters(filters);
  }

  void _clearFilters() {
    final previous = context.read<AssignmentListProvider>().filters;
    _show(const AssignmentFilters());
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
    context.push(AppRoutes.assignmentNew);
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssignmentListProvider>();
    final canCreate = can(widget.user.role, AppAction.assignmentCreate);
    return Scaffold(
      floatingActionButton: canCreate
          ? ModuleFab(
              module: AppModule.assignments,
              icon: AppIcons.add,
              label: 'Zimmetle',
              onPressed: _openForm,
            )
          : null,
      appBar: AppBar(
        title: Text(AppSection.assignments.label(widget.user.role)),
      ),
      body: PagedListView(
        list: list,
        module: AppModule.assignments,
        scrollController: _scroll,
        hasFab: canCreate,
        filterBar: AssignmentFilterBar(searchController: _search),
        totalText: '${list.total} zimmet',
        empty: _emptyInfo(list),
        itemBuilder: (assignment) => _AssignmentTile(
          key: ValueKey(assignment.id),
          assignment: assignment,
          showsEmployee: list.showsAll,
        ),
      ),
    );
  }

  EmptyListInfo _emptyInfo(AssignmentListProvider list) {
    if (list.isFiltered) {
      return EmptyListInfo(
        icon: AppIcons.assignmentInd,
        illustration: IllustrationKind.noResults,
        message: list.showsAll
            ? 'Aramanızla eşleşen zimmet yok'
            : 'Bu durumda zimmetiniz yok',
        hint: list.showsAll
            ? 'Aramayı kısaltın veya filtreleri kaldırın.'
            : 'Filtreyi kaldırınca bütün zimmetleriniz görünür.',
        action: FilledButton.tonal(
          onPressed: _clearFilters,
          child: const Text('Filtreleri temizle'),
        ),
      );
    }
    return EmptyListInfo(
      icon: AppIcons.assignmentInd,
      message: list.showsAll
          ? 'Henüz zimmet yok'
          : 'Üzerinize zimmetli cihaz yok',
      hint: list.showsAll
          ? 'Çalışanlara verilen cihazlar burada görünür.'
          : 'Size bir cihaz verildiğinde burada görünür.',
      action: list.showsAll
          ? FilledButton.tonal(
              onPressed: _openForm,
              child: const Text('Zimmetle'),
            )
          : null,
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({
    super.key,
    required this.assignment,
    required this.showsEmployee,
  });

  final Assignment assignment;

  /// Kendi zimmetlerini gören çalışana kendi adı yazılmaz.
  final bool showsEmployee;

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final given = formatDate(a.assignedAt.toLocal());
    final returnedAt = a.returnedAt;
    final dates = returnedAt == null
        ? '$given tarihinde verildi'
        : '$given - ${formatDate(returnedAt.toLocal())}';
    return AppListRow(
      leading: ModuleBadge(
        module: AppModule.assignments,
        icon: StatusChip.assignmentIconOf(a.state),
        heroId: a.id,
      ),
      title: a.assetName,
      details:
          '${[a.assetTag, if (showsEmployee) a.employeeName].join(' · ')}'
          '\n$dates',
      trailing: StatusChip.assignment(a.state),
      trailingBelowOnPhone: true,
      onTap: () {
        // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
        FocusManager.instance.primaryFocus?.unfocus();
        context.push(
          '${AppSection.assignments.route}/${a.id}',
          extra: a.state.name,
        );
      },
    );
  }
}
