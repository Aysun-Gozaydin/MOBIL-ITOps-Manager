import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../models/enums.dart';
import 'status_chip.dart';

/// Talebin önceliği. Aynı tondaki durum etiketinden ikonuyla ayrılır (NFR-10, docs/05).
class PriorityChip extends StatelessWidget {
  const PriorityChip(this.priority, {super.key});

  final TicketPriority priority;

  static StatusTone toneOf(TicketPriority priority) => switch (priority) {
    TicketPriority.low => StatusTone.neutral,
    TicketPriority.medium => StatusTone.active,
    TicketPriority.high => StatusTone.warning,
    TicketPriority.critical => StatusTone.danger,
  };

  static IconData iconOf(TicketPriority priority) => switch (priority) {
    TicketPriority.low => AppIcons.keyboardArrowDown,
    TicketPriority.medium => AppIcons.dragHandle,
    TicketPriority.high => AppIcons.keyboardArrowUp,
    TicketPriority.critical => AppIcons.keyboardDoubleArrowUp,
  };

  @override
  Widget build(BuildContext context) => Semantics(
    // Yalnızca "Orta" okunursa neyin orta olduğu anlaşılmaz.
    label: 'Öncelik: ${priority.label}',
    excludeSemantics: true,
    child: StatusChip(
      label: priority.label,
      tone: toneOf(priority),
      icon: iconOf(priority),
    ),
  );
}
