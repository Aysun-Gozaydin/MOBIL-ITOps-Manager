import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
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
