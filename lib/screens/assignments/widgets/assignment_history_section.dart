import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/view_status.dart';
import '../../../models/assignment.dart';
import '../../../providers/assignment_history_provider.dart';
import '../../../widgets/app_timeline.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/skeleton.dart';
import '../../../widgets/status_chip.dart';

/// Cihazı bugüne kadar kullananlar, en yeni üstte (FR-23).
class AssignmentHistorySection extends StatelessWidget {
  const AssignmentHistorySection({super.key, required this.currentId});

  /// Detayı gösterilen kayıt; çizelgede işaretlenir.
  final int currentId;

  @override
  Widget build(BuildContext context) {
    final history = context.watch<AssignmentHistoryProvider>();
    return SectionCard(
      title: 'Cihazın zimmet geçmişi',
      icon: AppIcons.devices,
      module: AppModule.assignments,
      spacing: AppSizes.lg,
      footer: history.status == ViewStatus.error
          ? CardAction(
              label: 'Tekrar dene',
              icon: AppIcons.refresh,
              iconAlignment: IconAlignment.start,
              onPressed: history.load,
            )
          : null,
      children: switch (history.status) {
        ViewStatus.loading => const [
          AppSkeleton(
            child: Column(
              spacing: AppSizes.sm,
              children: [
                SkeletonBox(widthFactor: 0.6),
                SkeletonBox(widthFactor: 0.9),
              ],
            ),
          ),
        ],
        ViewStatus.error => [Text(history.error!.message)],
        ViewStatus.empty => const [Text('Henüz zimmet yok')],
        ViewStatus.data => [
          AppTimeline(entries: [for (final a in history.items) _entryOf(a)]),
        ],
      },
    );
  }

  TimelineEntry _entryOf(Assignment a) {
    final returnedAt = a.returnedAt;
    return TimelineEntry(
      icon: StatusChip.assignmentIconOf(a.state),
      tone: StatusChip.assignmentToneOf(a.state),
      title: a.employeeName,
      time: a.assignedAt,
      details: [
        returnedAt == null
            ? a.state.label
            : '${a.state.label}: ${formatDate(returnedAt.toLocal())}',
        if (a.id == currentId) 'Şu an baktığınız kayıt',
      ],
      actor: a.assignedByName,
    );
  }
}
