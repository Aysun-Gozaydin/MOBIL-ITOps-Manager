import 'package:flutter/material.dart';

/// E-posta alanı (giriş ve kayıt).
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    required this.validator,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;

  /// Backend'in bu alan için verdiği hata.
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      forceErrorText: errorText,
      onChanged: onChanged,
      autocorrect: false,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.username],
      decoration: const InputDecoration(labelText: 'E-posta *'),
    );
  }
}
