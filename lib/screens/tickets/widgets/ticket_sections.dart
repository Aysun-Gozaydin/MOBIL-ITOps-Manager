import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_router.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../models/ticket.dart';
import '../../../models/user.dart';
import '../../../widgets/app_timeline.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/status_chip.dart';
import 'ticket_comments.dart';

/// Talep detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class TicketSections extends StatelessWidget {
  const TicketSections({super.key, required this.detail, required this.user});

  final TicketDetail detail;
  final User user;

  @override
  Widget build(BuildContext context) {
    final note = detail.resolutionNote;
    final minutes = detail.resolutionMinutes;
    final description = _section('Açıklama', AppIcons.info, [
      Text(detail.description ?? 'Açıklama yazılmamış'),
    ]);
    final resolution = note == null
        ? null
        : _section('Çözüm', AppIcons.checkCircle, [
            Text(note),
            if (minutes != null)
              InfoRow(
                // Çözülmeden kapatılan talepte süre, kapanana kadar geçen zamandır.
                label: detail.ticket.status == TicketStatus.closed
                    ? 'Sonuçlanma süresi'
                    : 'Çözüm süresi',
                value: formatMinutes(minutes),
              ),
          ]);
    final comments = TicketComments(detail: detail, user: user);
    final info = _info(context);
    final maintenance = _maintenance(context);
    final history = _section('Durum geçmişi', AppIcons.history, [
      AppTimeline(
        entries: [
          // Backend eskiden yeniye döner; en yeni üstte gösterilir.
          for (final item in detail.history.reversed)
            TimelineEntry(
              icon: StatusChip.ticketIconOf(item.newStatus),
              tone: StatusChip.ticketToneOf(item.newStatus),
              title: item.title,
              time: item.changedAt,
              actor: item.changedByName,
            ),
        ],
      ),
    ], spacing: AppSizes.lg);

    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([
        description,
        ?resolution,
        info,
        ?maintenance,
        comments,
        history,
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(flex: 3, child: _column([description, ?resolution, comments])),
        Expanded(flex: 2, child: _column([info, ?maintenance, history])),
      ],
    );
  }

  /// Talebin cihazına bakım planlama (FR-38). Cihazsız talepte ve iş bittikten sonra yoktur.
  Widget? _maintenance(BuildContext context) {
    final ticket = detail.ticket;
    final assetId = ticket.assetId;
    final isFinished =
        ticket.status == TicketStatus.resolved ||
        ticket.status == TicketStatus.closed;
    if (assetId == null ||
        isFinished ||
        !can(user.role, AppAction.maintenanceCreate)) {
      return null;
    }
    return SectionCard(
      title: 'Bakım',
      icon: AppIcons.build,
      module: AppModule.tickets,
      footer: CardAction(
        label: 'Bakım planla',
        icon: AppIcons.chevronRight,
        onPressed: () => context.push(
          AppRoutes.maintenanceNewFor(assetId, ticketId: ticket.id),
        ),
      ),
      children: const [],
    );
  }

  Widget _info(BuildContext context) {
    final ticket = detail.ticket;
    final assetId = ticket.assetId;
    // Çalışan yalnızca o an kendisindeki cihazı açabilir; cihaz iade edilmiş olabilir.
    final opensAsset =
        assetId != null && can(user.role, AppAction.assetListAll);
    final card = _section('Bilgiler', AppIcons.confirmationNumber, [
      InfoRow(
        label: 'Açan',
        value: '${ticket.requesterName} (${ticket.requesterDepartment})',
      ),
      InfoRow(label: 'Atanan', value: ticket.assigneeName ?? 'Henüz atanmadı'),
      InfoRow(label: 'Açılış', value: formatDateTime(ticket.createdAt)),
      if (assetId != null)
        InfoRow(
          label: 'Cihaz',
          value: ticket.assetTag ?? '#$assetId',
          hasLink: opensAsset,
        ),
    ]);
    if (!opensAsset) return card;
    // Satır diğerleriyle aynı aralıktadır; 48 dp'lik dokunma alanı kartın alt boşluğuna yayılır.
    return Stack(
      children: [
        card,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: AppSizes.minTouchTarget,
          child: Semantics(
            button: true,
            label: '${ticket.assetTag ?? 'Cihaz'} cihazını aç',
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppSizes.radius),
                ),
                onTap: () =>
                    context.push('${AppSection.assets.route}/$assetId'),
              ),
            ),
          ),
        ),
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
    module: AppModule.tickets,
    spacing: spacing,
    children: children,
  );

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: children,
  );
}
