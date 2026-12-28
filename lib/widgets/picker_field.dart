import 'package:flutter/material.dart';

import '../core/app_icons.dart';

/// Panelden seçilen kayıt alanı (cihaz, çalışan, sorumlu). Değeri form tutar; dokununca [onPick] paneli açar.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    this.emptyError,
    required this.onPick,
    this.serverError,
  });

  final String label;

  /// Seçilen kaydın yazısı; seçilmediyse null.
  final String? value;

  /// Seçilmediyse gösterilen hata; null ise alan isteğe bağlıdır.
  final String? emptyError;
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
            labelText: emptyError == null ? label : '$label *',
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
