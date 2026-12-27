import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../models/assignment.dart';
import '../../../models/enums.dart';
import '../../../widgets/app_timeline.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/status_chip.dart';
import 'assignment_history_section.dart';

/// Zimmet detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class AssignmentSections extends StatelessWidget {
  const AssignmentSections({
    super.key,
    required this.assignment,
    required this.role,
  });

  final Assignment assignment;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final info = [
      _asset(context),
      _person(context),
      _delivery(),
      if (!assignment.state.isActive) _return(),
    ];
    final history = [
      _section('Zimmet akışı', AppIcons.history, [
        AppTimeline(entries: _flow()),
      ], spacing: AppSizes.lg),
      if (can(role, AppAction.assignmentListAll))
        AssignmentHistorySection(currentId: assignment.id),
    ];
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([...info, ...history]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(child: _column(info)),
        Expanded(child: _column(history)),
      ],
    );
  }

  Widget _asset(BuildContext context) {
    final a = assignment;
    // İade edilen cihaz artık çalışanın değildir, detayı ona 403 döner.
    final opensAsset = can(role, AppAction.assetListAll) || a.state.isActive;
    return _section(
      'Cihaz',
      AppIcons.devices,
      [
        InfoRow(label: 'Etiket', value: a.assetTag),
        InfoRow(label: 'Kategori', value: a.categoryName),
        if (a.serialNumber case final serial?)
          InfoRow(label: 'Seri no', value: serial),
        // Devret düğmesinin neden olmadığı, düğmeyi bekleyen role yazılır.
        if (can(role, AppAction.assignmentTransfer))
          if (transferLockReason(a) case final reason?)
            Text(reason, style: Theme.of(context).textTheme.bodySmall),
      ],
      footer: opensAsset
          ? CardAction(
              label: 'Cihaz detayını aç',
              icon: AppIcons.chevronRight,
              onPressed: () =>
                  context.push('${AppSection.assets.route}/${a.assetId}'),
            )
          : null,
    );
  }

  Widget _person(BuildContext context) {
    final a = assignment;
    final text = Theme.of(context).textTheme;
    return _section('Kişi', AppIcons.person, [
      Row(
        spacing: AppSizes.lg,
        children: [
          // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
          ExcludeSemantics(
            child: InitialsAvatar(
              name: a.employeeName,
              module: AppModule.assignments,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.employeeName, style: text.titleSmall),
                Text(
                  [a.departmentName, ?a.employeeTitle].join(' · '),
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _delivery() {
    final a = assignment;
    final acknowledgedAt = a.acknowledgedAt;
    return _section('Teslim', AppIcons.assignmentInd, [
      InfoRow(label: 'Veriliş', value: formatDateTime(a.assignedAt)),
      InfoRow(label: 'Veren', value: a.assignedByName),
      InfoRow(label: 'Teslim durumu', value: a.deliveryCondition.label),
      if (a.notes case final notes?) InfoRow(label: 'Not', value: notes),
      InfoRow(
        label: 'Teslim onayı',
        value: acknowledgedAt != null
            ? formatDateTime(acknowledgedAt)
            : a.state.isActive
            ? 'Bekliyor'
            : 'Onaylanmadı',
      ),
    ]);
  }

  /// Yalnızca kapanmış zimmette.
  Widget _return() {
    final a = assignment;
    return _section('İade', AppIcons.assignmentReturn, [
      InfoRow(label: 'Zaman', value: formatDateTime(a.returnedAt!)),
      if (a.returnedByName case final by?)
        InfoRow(label: 'İşlemi yapan', value: by),
      InfoRow(label: 'Türü', value: a.state.label),
      if (a.returnCondition case final condition?)
        InfoRow(label: 'İade durumu', value: condition.label),
      if (a.damageDescription case final damage?)
        InfoRow(label: 'Hasar', value: damage),
    ]);
  }

  /// Kaydın kendi tarihlerinden kurulur, ayrı istek yoktur. En yeni üstte.
  List<TimelineEntry> _flow() {
    final a = assignment;
    return [
      if (a.returnedAt case final time?)
        TimelineEntry(
          icon: StatusChip.assignmentIconOf(a.state),
          tone: StatusChip.assignmentToneOf(a.state),
          title: a.state == AssignmentState.transferred
              ? 'Devredildi'
              : 'İade alındı',
          time: time,
          actor: a.returnedByName,
        ),
      if (a.acknowledgedAt case final time?)
        TimelineEntry(
          icon: AppIcons.checkCircle,
          tone: StatusTone.positive,
          title: 'Teslim onaylandı',
          time: time,
          actor: a.employeeName,
        ),
      TimelineEntry(
        icon: AppIcons.assignmentInd,
        title: 'Zimmetlendi',
        time: a.assignedAt,
        actor: a.assignedByName,
      ),
    ];
  }

  static Widget _section(
    String title,
    IconData icon,
    List<Widget> children, {
    double spacing = AppSizes.sm,
    Widget? footer,
  }) => SectionCard(
    title: title,
    icon: icon,
    module: AppModule.assignments,
    spacing: spacing,
    footer: footer,
    children: children,
  );

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: children,
  );
}
