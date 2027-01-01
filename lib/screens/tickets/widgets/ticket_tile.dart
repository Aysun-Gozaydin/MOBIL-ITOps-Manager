import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_menu.dart';
import '../../../core/permissions.dart';
import '../../../models/ticket.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/priority_chip.dart';
import '../../../widgets/status_chip.dart';

/// Talep satırı: talep listesi ve genel arama.
class TicketTile extends StatelessWidget {
  const TicketTile({
    super.key,
    required this.ticket,
    required this.showsRequester,
  });

  final TicketItem ticket;

  /// Kendi taleplerini gören çalışana açan değil, ilgilenen kişi yazılır.
  final bool showsRequester;

  @override
  Widget build(BuildContext context) {
    final person = showsRequester
        ? ticket.requesterName
        : ticket.assigneeName ?? 'Atanmadı';
    return AppListRow(
      leading: ModuleBadge(
        module: AppModule.tickets,
        icon: ticket.category.icon,
        heroId: ticket.id,
      ),
      title: ticket.title,
      details: '#${ticket.id} · $person',
      note: ticket.ageText,
      trailing: StatusChip.ticket(ticket.status),
      // Hepsinde yazsa acil olan seçilemezdi.
      secondTrailing: ticket.priority.isUrgent
          ? PriorityChip(ticket.priority)
          : null,
      onTap: () {
        // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
        FocusManager.instance.primaryFocus?.unfocus();
        context.push(
          '${AppSection.tickets.route}/${ticket.id}',
          extra: ticket.category.name,
        );
      },
    );
  }
}
