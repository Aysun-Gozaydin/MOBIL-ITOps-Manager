import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../core/user_rules.dart';
import '../models/assignment.dart';
import '../models/enums.dart';

/// Kaydın durumunu renk, ikon ve yazıyla gösteren etiket. Renk tek başına anlam taşımaz (docs/05).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  StatusChip.asset(AssetStatus status, {super.key})
    : label = status.label,
      tone = toneOf(status),
      icon = null;

  StatusChip.ticket(TicketStatus status, {super.key})
    : label = status.label,
      tone = ticketToneOf(status),
      icon = ticketIconOf(status);

  StatusChip.assignment(AssignmentState state, {super.key})
    : label = state.label,
      tone = assignmentToneOf(state),
      icon = assignmentIconOf(state);

  /// Geciken plan kendi etiketini alır; gecikme cevaptaki `overdue` alanından gelir.
  StatusChip.maintenance(
    MaintenanceStatus status, {
    super.key,
    bool isOverdue = false,
  }) : label = isOverdue ? 'Gecikti' : status.label,
       tone = maintenanceToneOf(status, isOverdue: isOverdue),
       icon = maintenanceIconOf(status, isOverdue: isOverdue);

  StatusChip.account(AccountState state, {super.key})
    : label = state.label,
      tone = accountToneOf(state),
      icon = accountIconOf(state);

  final String label;
  final StatusTone tone;

  /// Verilmezse tonun ikonu.
  final IconData? icon;

  /// Cihaz durumunun tonu; ana sayfadaki kartlar da bunu kullanır.
  static StatusTone toneOf(AssetStatus status) => switch (status) {
    AssetStatus.available => StatusTone.positive,
    AssetStatus.assigned => StatusTone.active,
    AssetStatus.inMaintenance => StatusTone.warning,
    AssetStatus.faulty => StatusTone.danger,
    AssetStatus.retired => StatusTone.neutral,
  };

  /// Talep durumunun tonu; durum geçmişi de bunu kullanır (docs/05).
  static StatusTone ticketToneOf(TicketStatus status) => switch (status) {
    TicketStatus.open || TicketStatus.inProgress => StatusTone.active,
    TicketStatus.waiting => StatusTone.warning,
    TicketStatus.resolved => StatusTone.positive,
    TicketStatus.closed => StatusTone.neutral,
  };

  /// Talep durumunun ikonu. Cihaz durumlarıyla paylaşılmaz; ⚠ yalnızca sorun bildirir (docs/05).
  static IconData ticketIconOf(TicketStatus status) => switch (status) {
    TicketStatus.open => AppIcons.inbox,
    TicketStatus.inProgress => AppIcons.autorenew,
    TicketStatus.waiting => AppIcons.hourglassTop,
    TicketStatus.resolved => AppIcons.checkCircle,
    TicketStatus.closed => AppIcons.doNotDisturbOn,
  };

  /// Zimmet durumunun tonu; zimmet akışı da bunu kullanır (docs/modules/assignments.md "Etiketler").
  static StatusTone assignmentToneOf(AssignmentState state) => switch (state) {
    AssignmentState.pending => StatusTone.warning,
    AssignmentState.received => StatusTone.positive,
    AssignmentState.returned ||
    AssignmentState.transferred => StatusTone.neutral,
  };

  static IconData assignmentIconOf(AssignmentState state) => switch (state) {
    AssignmentState.pending => AppIcons.assignmentLate,
    AssignmentState.received => AppIcons.checkCircle,
    AssignmentState.returned => AppIcons.assignmentReturn,
    AssignmentState.transferred => AppIcons.swapHoriz,
  };

  /// Bakım durumunun tonu; durum geçmişi de bunu kullanır (docs/modules/maintenance.md).
  static StatusTone maintenanceToneOf(
    MaintenanceStatus status, {
    bool isOverdue = false,
  }) => switch (status) {
    _ when isOverdue => StatusTone.danger,
    MaintenanceStatus.planned ||
    MaintenanceStatus.inProgress => StatusTone.active,
    MaintenanceStatus.waiting => StatusTone.warning,
    MaintenanceStatus.completed => StatusTone.positive,
    MaintenanceStatus.cancelled => StatusTone.neutral,
  };

  static IconData maintenanceIconOf(
    MaintenanceStatus status, {
    bool isOverdue = false,
  }) => switch (status) {
    _ when isOverdue => AppIcons.eventBusy,
    MaintenanceStatus.planned => AppIcons.event,
    MaintenanceStatus.inProgress => AppIcons.autorenew,
    MaintenanceStatus.waiting => AppIcons.hourglassTop,
    MaintenanceStatus.completed => AppIcons.checkCircle,
    MaintenanceStatus.cancelled => AppIcons.doNotDisturbOn,
  };

  /// Hesap durumunun tonu (docs/modules/user-role-management.md "Veri modelleri").
  static StatusTone accountToneOf(AccountState state) => switch (state) {
    AccountState.pending => StatusTone.warning,
    AccountState.active => StatusTone.positive,
    AccountState.disabled => StatusTone.neutral,
    AccountState.rejected => StatusTone.danger,
  };

  static IconData accountIconOf(AccountState state) => switch (state) {
    AccountState.pending => AppIcons.hourglassTop,
    AccountState.active => AppIcons.checkCircle,
    AccountState.disabled => AppIcons.lock,
    AccountState.rejected => AppIcons.doNotDisturbOn,
  };

  /// Renkleri ayırt edemeyen kullanıcı için her tonun ikonu farklıdır (NFR-10).
  static IconData iconOf(StatusTone tone) => switch (tone) {
    StatusTone.positive => AppIcons.checkCircle,
    StatusTone.active => AppIcons.timelapse,
    StatusTone.warning => AppIcons.warning,
    StatusTone.danger => AppIcons.error,
    StatusTone.neutral => AppIcons.doNotDisturbOn,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (background, foreground) = theme.extension<StatusColors>()!.of(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSizes.xs,
        children: [
          Icon(
            icon ?? iconOf(tone),
            size: AppSizes.iconSmall,
            color: foreground,
          ),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
