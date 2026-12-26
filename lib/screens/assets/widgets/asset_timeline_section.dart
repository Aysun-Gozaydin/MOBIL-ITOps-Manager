import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/view_status.dart';
import '../../../models/asset_event.dart';
import '../../../providers/asset_timeline_provider.dart';
import '../../../widgets/section_card.dart';

/// Cihazın yaşam döngüsü, en yeni olay üstte (FR-21).
class AssetTimelineSection extends StatelessWidget {
  const AssetTimelineSection({super.key});

  @override
  Widget build(BuildContext context) {
    final timeline = context.watch<AssetTimelineProvider>();
    return SectionCard(
      title: 'Yaşam döngüsü',
      children: switch (timeline.status) {
        ViewStatus.loading => const [
          Center(child: CircularProgressIndicator()),
        ],
        ViewStatus.error => [
          Text(timeline.error!.message),
          TextButton.icon(
            onPressed: timeline.load,
            icon: const Icon(Icons.refresh),
            label: const Text('Tekrar dene'),
          ),
        ],
        ViewStatus.empty => const [Text('Henüz olay yok')],
        ViewStatus.data => [
          for (final event in timeline.events) _EventRow(event),
        ],
      },
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow(this.event);

  final AssetEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [event.subject, event.change, event.note].nonNulls;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.md,
        children: [
          Icon(_icon, size: AppSizes.xl, color: theme.colorScheme.primary),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.type.label, style: theme.textTheme.titleSmall),
                for (final detail in details)
                  Text(detail, style: theme.textTheme.bodyMedium),
                Text(
                  [formatDateTime(event.time), ?event.actorName].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon => switch (event.type) {
    AssetEventType.created => Icons.add_circle_outline,
    AssetEventType.assigned => Icons.assignment_ind_outlined,
    AssetEventType.returned => Icons.assignment_return_outlined,
    AssetEventType.transferred => Icons.swap_horiz,
    AssetEventType.location => Icons.place_outlined,
    AssetEventType.fault => Icons.report_problem_outlined,
    AssetEventType.faultClosed => Icons.check_circle_outline,
    AssetEventType.maintenance => Icons.build_outlined,
    AssetEventType.warrantySent ||
    AssetEventType.warrantyReturned => Icons.verified_user_outlined,
    AssetEventType.ticket => Icons.confirmation_number_outlined,
  };
}
