import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../models/enums.dart';
import '../../../models/maintenance.dart';
import '../../../providers/form_submit_provider.dart';
import '../../../widgets/choice_field.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/picker_field.dart';

/// Formun cihaz ve tür alanları. Düzenlemede ([item] varsa) ikisi de yalnızca okunur.
class MaintenanceTargetFields extends StatelessWidget {
  const MaintenanceTargetFields({
    super.key,
    required this.item,
    required this.form,
    required this.assetLabel,
    required this.onPickAsset,
    required this.type,
    required this.onTypeChanged,
    required this.ticketId,
  });

  final MaintenanceItem? item;
  final FormSubmitProvider form;
  final String? assetLabel;
  final Future<void> Function() onPickAsset;
  final MaintenanceType? type;
  final ValueChanged<MaintenanceType> onTypeChanged;
  final int? ticketId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: [
      if (item case final item?) ...[
        InfoRow(label: 'Cihaz', value: '${item.assetModel} (${item.assetTag})'),
        InfoRow(label: 'Bakım türü', value: item.type.label),
      ] else ...[
        PickerField(
          label: 'Cihaz',
          value: assetLabel,
          emptyError: 'Cihaz zorunludur',
          serverError: form.fieldError('assetId'),
          onPick: onPickAsset,
        ),
        ChoiceField<MaintenanceType>(
          label: 'Bakım türü',
          options: MaintenanceType.values,
          value: type,
          emptyError: 'Bakım türü zorunludur',
          serverError: form.fieldError('maintenanceType'),
          onChanged: onTypeChanged,
        ),
      ],
      if (ticketId != null) InfoRow(label: 'Bağlı talep', value: '#$ticketId'),
    ],
  );
}
