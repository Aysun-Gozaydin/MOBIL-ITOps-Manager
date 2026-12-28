import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/validators.dart';
import '../../../models/enums.dart';
import '../../../widgets/choice_field.dart';
import 'assignment_errors.dart';
import 'assignment_form_mode.dart';

/// Formun "Fiziksel durum" alanları: durum, zimmetlemede not, "Hasarlı"da açıklama, iadede "Arızalı yap".
class AssignmentConditionFields extends StatelessWidget {
  const AssignmentConditionFields({
    super.key,
    required this.mode,
    required this.condition,
    required this.onConditionChanged,
    required this.notes,
    required this.damage,
    required this.onTextChanged,
    required this.fieldError,
    required this.markFaulty,
    required this.onMarkFaultyChanged,
  });

  static const _maxDamage = 500;
  static const _maxNotes = 255;

  final AssignmentFormMode mode;
  final PhysicalCondition? condition;
  final ValueChanged<PhysicalCondition> onConditionChanged;
  final TextEditingController notes;
  final TextEditingController damage;
  final VoidCallback onTextChanged;

  /// Backend'in alan için verdiği hata; alan adı üç uçta farklıdır.
  final String? Function(String field) fieldError;
  final bool markFaulty;

  /// Null ise anahtar gösterilmez.
  final ValueChanged<bool>? onMarkFaultyChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: [
      ChoiceField<PhysicalCondition>(
        label: switch (mode) {
          AssignmentFormMode.assign => 'Teslim durumu',
          AssignmentFormMode.giveBack => 'İade durumu',
          AssignmentFormMode.transfer => 'Devir durumu',
        },
        options: PhysicalCondition.values,
        value: condition,
        emptyError: mode == AssignmentFormMode.giveBack
            ? 'İade fiziksel durumu zorunludur'
            : 'Fiziksel durum zorunludur',
        serverError: fieldError(switch (mode) {
          AssignmentFormMode.assign => 'deliveryCondition',
          AssignmentFormMode.giveBack => 'returnCondition',
          AssignmentFormMode.transfer => 'condition',
        }),
        onChanged: onConditionChanged,
      ),
      if (mode == AssignmentFormMode.assign)
        TextFormField(
          controller: notes,
          minLines: 2,
          maxLines: 5,
          onChanged: (_) => onTextChanged(),
          validator: (v) => Validators.maxLength(
            v,
            _maxNotes,
            'Not en fazla $_maxNotes karakter',
          ),
          decoration: InputDecoration(
            labelText: 'Not',
            alignLabelWithHint: true,
            helperText: 'Çanta, şarj aleti gibi verilenler',
            errorText: fieldError('notes'),
          ),
        )
      else if (condition == PhysicalCondition.damaged)
        TextFormField(
          controller: damage,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => onTextChanged(),
          validator: (v) =>
              Validators.required(v, damageRequired) ??
              Validators.maxLength(
                v,
                _maxDamage,
                'Hasar açıklaması en fazla $_maxDamage karakter',
              ),
          decoration: InputDecoration(
            labelText: 'Hasar açıklaması *',
            alignLabelWithHint: true,
            errorText: fieldError('damageDescription'),
          ),
        ),
      if (onMarkFaultyChanged != null)
        // Satırın kendi iç boşluğu kartın alt boşluğuna eklenmesin; dokunma alanı 48 dp kalır.
        ListTileTheme.merge(
          minTileHeight: AppSizes.minTouchTarget,
          minVerticalPadding: 0,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cihazı "Arızalı" yap'),
            subtitle: const Text('Kapalıysa cihaz "Müsait" olur'),
            value: markFaulty,
            onChanged: onMarkFaultyChanged,
          ),
        ),
    ],
  );
}
