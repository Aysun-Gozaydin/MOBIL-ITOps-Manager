import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/validators.dart';
import '../../../models/user.dart';
import '../../../providers/form_submit_provider.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/form_widgets.dart';

/// Telefonu düzenler (FR-53). Kaydedildiyse güncel kullanıcıyla, vazgeçildiyse veya değer
/// değişmediyse null ile kapanır. Oturumu değiştirmez; onu, panel kapandıktan sonra çağıran yapar.
Future<User?> showPhoneSheet(
  BuildContext context, {
  required String? phone,
  required Future<User> Function(String phone) save,
}) => showAppSheet<User>(
  context: context,
  title: phone == null ? 'Telefon ekle' : 'Telefonu güncelle',
  builder: (_) => _PhoneForm(phone: phone ?? '', save: save),
);

class _PhoneForm extends StatefulWidget {
  const _PhoneForm({required this.phone, required this.save});

  final String phone;
  final Future<User> Function(String phone) save;

  @override
  State<_PhoneForm> createState() => _PhoneFormState();
}

class _PhoneFormState extends State<_PhoneForm> {
  late final _phone = TextEditingController(text: widget.phone);
  final _submit = FormSubmitProvider();
  String? _fieldError;

  String get _text => _phone.text.trim();

  @override
  void dispose() {
    _phone.dispose();
    _submit.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _submit.clearError();
    // "Telefon numaranız silinecek." yazısı da buna bağlıdır.
    setState(() => _fieldError = null);
  }

  Future<void> _save() async {
    // Kayıtlı eski değer bugünkü kurala uymayabilir; değişmediyse denetlenmez.
    if (_text == widget.phone.trim()) return Navigator.pop(context);
    final fieldError = Validators.phone(_text);
    setState(() => _fieldError = fieldError);
    if (fieldError != null) return;
    User? saved;
    final done = await _submit.submit(() async {
      saved = await widget.save(_text);
    });
    if (done && mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _submit,
    builder: (context, _) {
      final error = _submit.error;
      final fieldError = _fieldError ?? _submit.fieldError('phone');
      // Gönderirken kapanırsa sonuç gösterilemezdi.
      return PopScope(
        canPop: !_submit.isSubmitting,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.lg,
          children: [
            TextField(
              controller: _phone,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              readOnly: _submit.isSubmitting,
              onChanged: _onChanged,
              decoration: InputDecoration(
                labelText: 'Telefon',
                errorText: fieldError,
              ),
            ),
            if (error != null && fieldError == null)
              MessageBox(message: error.message, isError: true),
            if (_text.isEmpty && widget.phone.isNotEmpty)
              const Text('Telefon numaranız silinecek.'),
            SubmitButton(form: _submit, label: 'Kaydet', onPressed: _save),
          ],
        ),
      );
    },
  );
}
