import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/permissions.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/form_submit_provider.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/password_field.dart';

/// Ekran 3: Parola değiştirme. Geçici parolada zorunlu (FR-04), diğer durumda isteğe bağlı (FR-05).
class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => FormSubmitProvider(),
    child: const _ChangePasswordForm(),
  );
}

class _ChangePasswordForm extends StatefulWidget {
  const _ChangePasswordForm();

  @override
  State<_ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<_ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final auth = context.read<AuthProvider>();
    final succeeded = await form.submit(
      () => auth.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      ),
    );
    if (!mounted) return;
    if (succeeded) {
      showSuccessMessage(context, 'Parolanız değiştirildi');
      // Zorunlu kipte altta ekran yoktur, ana sayfaya geçilir.
      context.canPop() ? context.pop() : context.go(AppSection.home.route);
    } else if (form.error?.type != AppErrorType.sessionExpired) {
      showFormError(context, form.error);
    }
  }

  String? _validateNew(String? value) {
    final error = Validators.newPassword(value);
    if (error != null) return error;
    return value == _current.text
        ? 'Yeni parola mevcut parolayla aynı olamaz'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final isForced = context.select<AuthProvider, bool>(
      (auth) => auth.mustChangePassword,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Parola değiştirme'),
        automaticallyImplyLeading: !isForced,
      ),
      body: Form(
        key: _formKey,
        child: FormBody(
          children: [
            if (isForced)
              const GradientHeader(
                title: 'Parolanızı yenileyin',
                leading: Icon(AppIcons.lock, color: ModulePalette.onGradient),
                subtitle:
                    'Geçici parolayla giriş yaptınız. Devam etmeden önce '
                    'parolanızı değiştirmelisiniz.',
              ),
            FormCard(
              children: [
                PasswordField(
                  controller: _current,
                  label: 'Mevcut parola',
                  errorText: form.fieldError('currentPassword'),
                  onChanged: (_) => form.clearError(),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Mevcut parola zorunludur'
                      : null,
                ),
                PasswordField(
                  controller: _new,
                  label: 'Yeni parola',
                  autofillHint: AutofillHints.newPassword,
                  errorText: form.fieldError('newPassword'),
                  onChanged: (_) => form.clearError(),
                  validator: _validateNew,
                ),
                PasswordField(
                  controller: _repeat,
                  label: 'Yeni parola tekrarı',
                  autofillHint: AutofillHints.newPassword,
                  onSubmitted: _submit,
                  validator: (value) =>
                      Validators.repeatedPassword(value, _new.text),
                ),
                SubmitButton(
                  form: form,
                  label: 'Parolayı değiştir',
                  onPressed: _submit,
                ),
              ],
            ),
            if (isForced)
              TextButton(
                onPressed: form.isSubmitting
                    ? null
                    : context.read<AuthProvider>().logout,
                child: const Text('Çıkış yap'),
              ),
          ],
        ),
      ),
    );
  }
}
