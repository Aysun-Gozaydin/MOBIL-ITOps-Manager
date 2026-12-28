import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_router.dart';
import '../../../core/formatters.dart';
import '../../../models/maintenance.dart';
import '../../../models/maintenance_filters.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/status_chip.dart';

/// Bakım satırı: bakım listesi ve genel arama.
class MaintenanceTile extends StatelessWidget {
  const MaintenanceTile({super.key, required this.item});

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
