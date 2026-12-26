import 'package:flutter/material.dart';

import '../../../core/app_icons.dart';

/// Gizli yazılan, göster/gizle düğmeli parola alanı.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofillHint = AutofillHints.password,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;

  /// Backend'in bu alan için verdiği hata.
  final String? errorText;
  final ValueChanged<String>? onChanged;

  /// Verilirse klavyede "bitti" düğmesi formu gönderir; verilmezse sonraki alana geçilir.
  final VoidCallback? onSubmitted;
  final String autofillHint;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = widget.onSubmitted;
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      forceErrorText: widget.errorText,
      onChanged: widget.onChanged,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      autofillHints: [widget.autofillHint],
      decoration: InputDecoration(
        labelText: '${widget.label} *',
        errorMaxLines: 2,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _hidden = !_hidden),
          tooltip: _hidden ? 'Parolayı göster' : 'Parolayı gizle',
          icon: Icon(_hidden ? AppIcons.visibility : AppIcons.visibilityOff),
        ),
      ),
    );
  }
}
