import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/validators.dart';
import '../../../models/maintenance.dart';
import '../../../providers/form_submit_provider.dart';

/// Formun "İş" bölümündeki değerler; düzenlemede kayıttakilerle dolu gelir.
class MaintenanceWorkValues {
  MaintenanceWorkValues(MaintenanceItem? item)
    : provider = TextEditingController(text: item?.serviceProvider),
      description = TextEditingController(text: item?.description),
      parts = TextEditingController(text: item?.partsReplaced),
      cost = TextEditingController(
        text: switch (item?.cost) {
          final cost? => formatNumber(cost),
          null => null,
        },
      ),
      coveredByWarranty = item?.coveredByWarranty ?? false;

  final TextEditingController provider;
  final TextEditingController description;
  final TextEditingController parts;
  final TextEditingController cost;
  bool coveredByWarranty;

  void dispose() {
    for (final controller in [provider, description, parts, cost]) {
      controller.dispose();
    }
  }
}

/// Servis, açıklama; düzenlemede ([showsResult]) parça, maliyet ve garanti de (FR-38, FR-40).
class MaintenanceWorkFields extends StatelessWidget {
  const MaintenanceWorkFields({
    super.key,
    required this.fields,
    required this.form,
    required this.showsResult,
    required this.onChanged,
  });

  static const _maxProvider = 150;
  static const _maxDescription = 5000;
  static const _maxParts = 500;

  final MaintenanceWorkValues fields;
  final FormSubmitProvider form;

  /// Yeni planda henüz yapılan iş yoktur; backend de bu alanları almaz.
  final bool showsResult;
  final void Function([VoidCallback? update]) onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: [
      _text(
        fields.provider,
        'Servis sağlayıcı',
        'serviceProvider',
        (v) => Validators.maxLength(
          v,
          _maxProvider,
          'Servis sağlayıcı en fazla $_maxProvider karakter',
        ),
      ),
      _text(
        fields.description,
        'Açıklama',
        'description',
        (v) => Validators.maxLength(
          v,
          _maxDescription,
          'Açıklama en fazla $_maxDescription karakter',
        ),
        lines: 3,
      ),
      if (showsResult) ..._resultFields(),
    ],
  );

  List<Widget> _resultFields() => [
    _text(
      fields.parts,
      'Değişen parça',
      'partsReplaced',
      (v) => Validators.maxLength(
        v,
        _maxParts,
        'Değişen parçalar en fazla $_maxParts karakter',
      ),
      lines: 2,
    ),
    _text(
      fields.cost,
      'Maliyet',
      'cost',
      (v) => Validators.decimal(
        v,
        min: 0,
        minMessage: 'Maliyet negatif olamaz',
        integerDigits: 10,
        fractionDigits: 2,
        digitsMessage: 'Maliyet en fazla 10 basamak ve 2 ondalık',
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      suffixText: '₺',
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Garanti kapsamında'),
      subtitle: const Text('Açıkken bu tutar maliyet raporuna eklenmez'),
      value: fields.coveredByWarranty,
      onChanged: (value) => onChanged(() => fields.coveredByWarranty = value),
    ),
  ];

  Widget _text(
    TextEditingController controller,
    String label,
    String field,
    FormFieldValidator<String> validator, {
    int lines = 1,
    TextInputType? keyboardType,
    String? suffixText,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    minLines: lines,
    maxLines: lines == 1 ? 1 : lines + 3,
    textInputAction: lines == 1 ? TextInputAction.next : null,
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: lines > 1,
      suffixText: suffixText,
      errorText: form.fieldError(field),
      errorMaxLines: 3,
    ),
  );
}
