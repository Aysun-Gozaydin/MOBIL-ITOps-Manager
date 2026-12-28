import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../models/department.dart';
import '../../providers/department_list_provider.dart';
import '../../repositories/department_repository.dart';
import '../../repositories/employee_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/filter_menu.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/status_chip.dart';

/// Ekran 25: Departman listesi (FR-57).
class DepartmentListScreen extends StatefulWidget {
  const DepartmentListScreen({super.key});

  @override
  State<DepartmentListScreen> createState() => _DepartmentListScreenState();
}

class _DepartmentListScreenState extends State<DepartmentListScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => DepartmentListProvider(
      departments: context.read<DepartmentRepository>(),
      employees: context.read<EmployeeRepository>(),
    )..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Departmanlar')),
      floatingActionButton: ModuleFab(
        module: AppModule.management,
        icon: AppIcons.add,
        label: 'Departman ekle',
        onPressed: () => context.push(AppRoutes.departmentNew),
      ),
      body: Consumer<DepartmentListProvider>(
        builder: (context, list, _) => PagedListView(
          list: list,
          module: AppModule.management,
          scrollController: _scroll,
          hasFab: true,
          filterBar: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenPadding,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilterMenu<bool>(
                name: 'Durum',
                value: list.activeFilter,
                options: const [true, false],
                labelOf: (active) => active ? 'Aktif' : 'Pasif',
                onChanged: list.setActiveFilter,
              ),
            ),
          ),
          totalText: '${list.total} departman',
          empty: _emptyInfo(list),
          itemBuilder: (department) => _DepartmentTile(
            key: ValueKey(department.id),
            department: department,
            employeeCount: list.employeeCountOf(department),
          ),
        ),
      ),
    ),
  );

  EmptyListInfo _emptyInfo(DepartmentListProvider list) => list.isFiltered
      ? EmptyListInfo(
          icon: AppIcons.apartment,
          illustration: IllustrationKind.noResults,
          message: list.activeFilter!
              ? 'Aktif departman yok'
              : 'Pasif departman yok',
          hint: 'Hepsini görmek için filtreyi kaldırın.',
          action: FilledButton.tonal(
            onPressed: () => list.setActiveFilter(null),
            child: const Text('Filtreleri temizle'),
          ),
        )
      : const EmptyListInfo(
          icon: AppIcons.apartment,
          message: 'Henüz departman yok',
          hint: 'Çalışanlar ve ortak cihazlar departmana bağlanır.',
        );
}

class _DepartmentTile extends StatelessWidget {
  const _DepartmentTile({
    super.key,
    required this.department,
    required this.employeeCount,
  });

  final Department department;
  final int? employeeCount;

  @override
  Widget build(BuildContext context) => AppListRow(
    leading: const ModuleBadge(
      module: AppModule.management,
      icon: AppIcons.apartment,
    ),
    title: department.name,
    details: employeeCount == null ? null : '$employeeCount aktif çalışan',
    trailing: department.active
        ? null
        : const StatusChip(
            label: 'Pasif',
            tone: StatusTone.neutral,
            icon: AppIcons.doNotDisturbOn,
          ),
    onTap: () => context.push(AppRoutes.departmentEdit(department.id)),
  );
}
