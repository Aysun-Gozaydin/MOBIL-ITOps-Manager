import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/formatters.dart';
import '../../../core/notification_text.dart';
import '../../../models/app_notification.dart';
import '../../../models/enums.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/status_chip.dart';

/// Türün modül rengi ve ikonu (docs/modules/notifications.md "Türler").
extension NotificationTypeStyle on NotificationType {
  AppModule get module => switch (this) {
    NotificationType.ticketAssigned ||
    NotificationType.ticketStatusChanged => AppModule.tickets,
    NotificationType.assetAssigned => AppModule.assignments,
    NotificationType.maintenanceUpcoming ||
    NotificationType.maintenanceOverdue => AppModule.maintenance,
    NotificationType.warrantyExpiring => AppModule.assets,
    NotificationType.general => AppModule.general,
  };

  IconData get icon => switch (this) {
    NotificationType.ticketAssigned => AppIcons.confirmationNumber,
    NotificationType.ticketStatusChanged => AppIcons.autorenew,
    NotificationType.assetAssigned => AppIcons.assignmentInd,
    NotificationType.maintenanceUpcoming => AppIcons.event,
    NotificationType.maintenanceOverdue => AppIcons.eventBusy,
    NotificationType.warrantyExpiring => AppIcons.verifiedUser,
    NotificationType.general => AppIcons.notifications,
  };
}

/// Bildirim satırı. Ayrı bir detay ekranı yoktur; ayrıntı ilgili kayıttadır.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.now,
    required this.onOpen,
    required this.onMenu,
    required this.onDelete,
  });

  final AppNotification notification;

  /// Göreli zaman buna göre yazılır.
  final DateTime now;
  final VoidCallback onOpen;

  /// İkisi de internet yokken null: düğme pasif olur, satır kaymaz (FR-63).
  final VoidCallback? onMenu;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => AppListRow(
    leading: ModuleBadge(
      module: notification.type.module,
      icon: notification.type.icon,
    ),
    title: notification.title,
    details: notificationText(notification),
    note: formatRelativeTime(notification.createdAt, now),
    isUnread: !notification.isRead,
    // Yanda "⋮" düğmesi de var; etiket telefonda alta iner.
    trailingBelowOnPhone: true,
    trailing: switch (notification.severity) {
      NotificationSeverity.critical => const StatusChip(
        label: 'Acil',
        tone: StatusTone.danger,
      ),
      NotificationSeverity.warning => const StatusChip(
        label: 'Önemli',
        tone: StatusTone.warning,
        icon: AppIcons.priorityHigh,
      ),
      NotificationSeverity.info => null,
    },
    onTap: onOpen,
    menu: IconButton(
      onPressed: onMenu,
      tooltip: 'Bildirim işlemleri',
      icon: const Icon(AppIcons.moreVert),
    ),
    swipeAction: switch (onDelete) {
      null => null,
      final onDelete => RowSwipeAction(
        icon: AppIcons.delete,
        label: 'Sil',
        module: notification.type.module,
        removesRow: true,
        onTriggered: onDelete,
      ),
    },
  );
}
