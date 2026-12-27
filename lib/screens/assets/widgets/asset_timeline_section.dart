import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/view_status.dart';
import '../../../models/asset_event.dart';
import '../../../providers/asset_timeline_provider.dart';
import '../../../widgets/app_timeline.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/skeleton.dart';

/// Cihazın yaşam döngüsü, en yeni olay üstte (FR-21).
class AssetTimelineSection extends StatelessWidget {
  const AssetTimelineSection({super.key});

  @override
  Widget build(BuildContext context) {
    final timeline = context.watch<AssetTimelineProvider>();
    return SectionCard(
      title: 'Yaşam döngüsü',
      icon: AppIcons.history,
      module: AppModule.assets,
      spacing: AppSizes.lg,
      footer: timeline.status == ViewStatus.error
          ? CardAction(
              label: 'Tekrar dene',
              icon: AppIcons.refresh,
              iconAlignment: IconAlignment.start,
              onPressed: timeline.load,
            )
          : null,
      children: switch (timeline.status) {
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
        ViewStatus.error => [Text(timeline.error!.message)],
        ViewStatus.empty => const [Text('Henüz olay yok')],
        ViewStatus.data => [
          AppTimeline(
            entries: [for (final event in timeline.events) _entryOf(event)],
          ),
        ],
      },
    );
  }
}

/// Olayı ortak çizelgenin satırına çevirir.
TimelineEntry _entryOf(AssetEvent event) {
  final (icon, tone) = switch (event.type) {
    AssetEventType.created => (AppIcons.addCircle, StatusTone.neutral),
    AssetEventType.assigned => (AppIcons.assignmentInd, StatusTone.active),
    AssetEventType.returned => (AppIcons.assignmentReturn, StatusTone.neutral),
    AssetEventType.transferred => (AppIcons.swapHoriz, StatusTone.active),
    AssetEventType.location => (AppIcons.locationOn, StatusTone.neutral),
    AssetEventType.fault => (AppIcons.report, StatusTone.danger),
    AssetEventType.faultClosed => (AppIcons.checkCircle, StatusTone.positive),
    AssetEventType.maintenance => (AppIcons.build, StatusTone.warning),
    AssetEventType.warrantySent || AssetEventType.warrantyReturned => (
      AppIcons.verifiedUser,
      StatusTone.active,
    ),
    AssetEventType.ticket => (AppIcons.confirmationNumber, StatusTone.active),
  };
  return TimelineEntry(
    icon: icon,
    tone: tone,
    title: event.type.label,
    time: event.time,
    details: [event.subject, event.change, event.note].nonNulls.toList(),
    actor: event.actorName,
  );
}
