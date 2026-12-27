import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../models/assignment.dart';
import '../../../models/enums.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/section_card.dart';

/// Panelden seçilen kayıt alanı (cihaz, çalışan). Değeri form tutar; dokununca [onPick] paneli açar.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.emptyError,
    required this.onPick,
    this.serverError,
  });

  final String label;

  /// Seçilen kaydın yazısı; seçilmediyse null.
  final String? value;
  final String emptyError;
  final Future<void> Function() onPick;
  final String? serverError;

  @override
  Widget build(BuildContext context) => FormField<String>(
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (_) => value == null ? emptyError : null,
    builder: (field) => Semantics(
      button: true,
      child: InkWell(
        onTap: () async {
          await onPick();
          // Seçim yapıldıysa "zorunludur" yazısı hemen kalkar.
          if (field.mounted && field.hasError) field.didChange(value);
        },
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: '$label *',
            errorText: field.errorText ?? serverError,
            errorMaxLines: 4,
            suffixIcon: const Icon(AppIcons.chevronRight),
          ),
          child: value == null ? null : Text(value!),
        ),
      ),
    ),
  );
}

/// Cihazın fiziksel durumu. İade ve devirde boş gelir, kullanıcı bakıp seçer (iş kuralı 7).
class ConditionField extends StatelessWidget {
  const ConditionField({
    super.key,
    required this.label,
    required this.value,
    required this.emptyError,
    required this.onChanged,
    this.serverError,
  });

  final String label;
  final PhysicalCondition? value;
  final String emptyError;
  final ValueChanged<PhysicalCondition> onChanged;
  final String? serverError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormField<PhysicalCondition>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) => value == null ? emptyError : null,
      builder: (field) {
        final error = field.errorText ?? serverError;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSizes.sm,
          children: [
            Text('$label *', style: theme.textTheme.titleSmall),
            Wrap(
              spacing: AppSizes.sm,
              children: [
                for (final condition in PhysicalCondition.values)
                  ChoiceChip(
                    label: Text(condition.label),
                    selected: condition == value,
                    onSelected: (_) {
                      onChanged(condition);
                      field.didChange(condition);
                    },
                  ),
              ],
            ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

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
