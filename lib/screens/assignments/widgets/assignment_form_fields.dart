import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/formatters.dart';
import '../../../models/assignment.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/section_card.dart';

/// İade ve devirde kapanacak zimmetin salt okunur özeti.
class CurrentAssignmentCard extends StatelessWidget {
  const CurrentAssignmentCard({super.key, required this.assignment});

  final Assignment assignment;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Şimdiki zimmet',
    icon: AppIcons.devices,
    module: AppModule.assignments,
    children: [
      InfoRow(label: 'Cihaz', value: assignment.assetName),
      InfoRow(label: 'Etiket', value: assignment.assetTag),
      InfoRow(label: 'Sahibi', value: assignment.employeeName),
      InfoRow(
        label: 'Veriliş',
        value: formatDate(assignment.assignedAt.toLocal()),
      ),
    ],
  );
}
