import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../models/maintenance.dart';
import '../../../widgets/app_timeline.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/status_chip.dart';

/// Bakım detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class MaintenanceSections extends StatelessWidget {
  const MaintenanceSections({super.key, required this.detail});

  final MaintenanceDetail detail;

  static const _missing = 'Girilmedi';

  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    final cost = item.cost;
    final plan = _section('Plan', AppIcons.event, [
      InfoRow(label: 'Planlanan', value: formatDate(item.scheduledDate)),
      if (item.startedDate case final date?)
        InfoRow(label: 'Başlangıç', value: formatDate(date)),
      if (item.completedDate case final date?)
        InfoRow(label: 'Bitiş', value: formatDate(date)),
      InfoRow(label: 'Sorumlu', value: item.assigneeName ?? 'Atanmamış'),
    ]);
    final work = _section('Yapılan iş', AppIcons.build, [
      InfoRow(label: 'Açıklama', value: item.description ?? _missing),
      InfoRow(label: 'Değişen parça', value: item.partsReplaced ?? _missing),
      InfoRow(
        label: 'Servis sağlayıcı',
        value: item.serviceProvider ?? _missing,
      ),
      InfoRow(
        label: 'Maliyet',
        value: cost == null ? _missing : formatMoney(cost),
      ),
      InfoRow(
        label: 'Garanti kapsamında',
        value: item.coveredByWarranty ? 'Evet' : 'Hayır',
      ),
    ]);
    final links = _links(context);
    final history = _section('Geçmiş', AppIcons.history, [
      AppTimeline(
        entries: [
          // Backend eskiden yeniye döner; en yeni üstte gösterilir.
          for (final event in detail.history.reversed)
            TimelineEntry(
              icon: StatusChip.maintenanceIconOf(event.newStatus),
              tone: StatusChip.maintenanceToneOf(event.newStatus),
              title: event.newStatus.label,
              time: event.changedAt,
              actor: event.changedByName,
            ),
        ],
      ),
    ], spacing: AppSizes.lg);

    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([plan, work, links, history]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(child: _column([plan, work])),
        Expanded(child: _column([links, history])),
      ],
    );
  }

  Widget _links(BuildContext context) {
    final item = detail.item;
    final ticketId = item.ticketId;
    final faultId = item.faultId;
    return SectionCard(
      title: 'Bağlantılar',
      icon: AppIcons.devices,
      module: AppModule.maintenance,
      footer: Column(
        children: [
          CardAction(
            label: 'Cihazı aç',
            icon: AppIcons.chevronRight,
            onPressed: () =>
                context.push('${AppSection.assets.route}/${item.assetId}'),
          ),
          if (ticketId != null)
            CardAction(
              label: 'Talep #$ticketId',
              icon: AppIcons.chevronRight,
              onPressed: () =>
                  context.push('${AppSection.tickets.route}/$ticketId'),
            ),
        ],
      ),
      children: [
        InfoRow(label: 'Cihaz', value: '${item.assetModel} (${item.assetTag})'),
        // Arıza ekranı yoktur; yalnızca numarası yazar.
        if (faultId != null) InfoRow(label: 'Arıza kaydı', value: '#$faultId'),
      ],
    );
  }

  static Widget _section(
    String title,
    IconData icon,
    List<Widget> children, {
    double spacing = AppSizes.sm,
  }) => SectionCard(
    title: title,
    icon: icon,
    module: AppModule.maintenance,
    spacing: spacing,
    children: children,
  );

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: children,
  );
}
