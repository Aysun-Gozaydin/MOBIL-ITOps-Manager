import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../models/asset_specs.dart';
import '../../../models/enums.dart';

/// Formdaki teknik özelliklerin değerleri. Kategori değişince yenisi oluşturulur, böylece önceki
/// türün alanları temizlenir.
class SpecFormValues {
  SpecFormValues(this.type, [Map<String, Object?> initial = const {}])
    : fields = specFieldsOf(type),
      _mustKeep = initial.isNotEmpty {
    for (final field in fields) {
      final value = initial[field.key];
      switch (field.kind) {
        case SpecFieldKind.toggle:
          selected[field.key] = value ?? false;
        case SpecFieldKind.choice:
          selected[field.key] = value;
        default:
          controllers[field.key] = TextEditingController(
            text: value is num ? formatNumber(value) : value as String? ?? '',
          );
      }
    }
  }

  final SpecType type;
  final List<SpecField> fields;

  /// Seçim ve işaret kutusu değerleri.
  final Map<String, Object?> selected = {};
  final Map<String, TextEditingController> controllers = {};

  /// Kayıtlı teknik özellik tamamen kaldırılamaz: backend boş isteği "dokunma" sayar (iş kuralı 8).
  /// Kullanıcı sildiğini sanmasın diye zorunlu alan istenmeye devam eder.
  final bool _mustKeep;

  bool get _hasValue => toMap().values.any((v) => v != null && v != false);

  /// İlk alan, herhangi bir değer girildiyse zorunludur (iş kuralı 7).
  bool isRequired(SpecField field) =>
      field == fields.first && (_mustKeep || _hasValue);

  Map<String, Object?> toMap() => {
    for (final field in fields)
      field.key: controllers.containsKey(field.key)
          ? field.parse(controllers[field.key]!.text)
          : selected[field.key],
  };

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}

/// Seçilen kategorinin teknik özellik alanları (FR-17, FR-18).
class AssetSpecFields extends StatelessWidget {
  const AssetSpecFields({
    super.key,
    required this.values,
    required this.fieldError,
    required this.onChanged,
  });

  final SpecFormValues values;

  /// Backend'in alan hatası; teknik alanlar `specs.ramGb` gibi adla gelir.
  final String? Function(String field) fieldError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: [for (final field in values.fields) _field(field)],
  );

  Widget _field(SpecField field) {
    final decoration = InputDecoration(
      labelText: field == values.fields.first
          ? '${field.label} *'
          : field.label,
      suffixText: field.unit,
      errorText: fieldError('specs.${field.key}'),
      errorMaxLines: 3,
    );
    switch (field.kind) {
      case SpecFieldKind.toggle:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          value: values.selected[field.key] == true,
          onChanged: (value) {
            values.selected[field.key] = value;
            onChanged();
          },
        );
      case SpecFieldKind.choice:
        return DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: values.selected[field.key] as String?,
          decoration: decoration,
          items: [
            if (field != values.fields.first)
              const DropdownMenuItem(child: Text('Seçilmedi')),
            for (final MapEntry(:key, :value) in field.options.entries)
              DropdownMenuItem(value: key, child: Text(value)),
          ],
          validator: (value) =>
              field.validate(value, required: values.isRequired(field)),
          onChanged: (value) {
            values.selected[field.key] = value;
            onChanged();
          },
        );
      default:
        return TextFormField(
          controller: values.controllers[field.key],
          decoration: decoration,
          keyboardType: field.isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          textInputAction: TextInputAction.next,
          validator: (value) =>
              field.validate(value, required: values.isRequired(field)),
          onChanged: (_) => onChanged(),
        );
    }
  }
}
