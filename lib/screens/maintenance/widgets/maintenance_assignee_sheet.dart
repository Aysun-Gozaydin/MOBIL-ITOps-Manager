import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../models/ticket.dart';
import '../../../repositories/ticket_repository.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/search_picker.dart';

/// Seçilen sorumlu; [staff] null ise "Atanmamış" seçilmiştir.
typedef AssigneeChoice = ({StaffWorkload? staff});

/// Bakımın sorumlusunu seçtirir (FR-38): aktif BT personeli, iş yüküyle. Vazgeçilirse null döner.
Future<AssigneeChoice?> showMaintenanceAssigneeSheet(
  BuildContext context, {
  required TicketRepository repository,
  required int? currentId,
}) => showAppSheet<AssigneeChoice>(
  context: context,
  title: 'Sorumlu seç',
  builder: (context) {
    void choose(StaffWorkload? staff) {
      AppHaptics.selection();
      Navigator.pop(context, (staff: staff));
    }

    Widget? checkIf(bool isCurrent) => isCurrent
        ? const Icon(AppIcons.check, semanticLabel: 'Şu anki seçim')
        : null;

    return SearchPicker<StaffWorkload?>(
      load: (_) async => [null, ...await repository.fetchWorkload()],
      emptyText: (_) => 'Atanabilecek BT personeli yok',
      rowOf: (staff) => staff == null
          ? ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Atanmamış'),
              subtitle: const Text('Sorumlu sonra seçilebilir'),
              trailing: checkIf(currentId == null),
              onTap: () => choose(null),
            )
          : ListTile(
              contentPadding: EdgeInsets.zero,
              // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
              leading: ExcludeSemantics(
                child: InitialsAvatar(
                  name: staff.name,
                  module: AppModule.maintenance,
                ),
              ),
              title: Text(staff.name),
              subtitle: Text(
                '${staff.openMaintenance} süren bakım · '
                '${staff.activeTickets} işlemdeki talep',
              ),
              trailing: checkIf(staff.employeeId == currentId),
              onTap: () => choose(staff),
            ),
    );
  },
);
