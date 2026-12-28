import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_menu.dart';
import '../../../core/permissions.dart';
import '../../../core/formatters.dart';
import '../../../models/assignment.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/status_chip.dart';

/// Zimmet satırı: zimmet listesi ve genel arama.
class AssignmentTile extends StatelessWidget {
  const AssignmentTile({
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
