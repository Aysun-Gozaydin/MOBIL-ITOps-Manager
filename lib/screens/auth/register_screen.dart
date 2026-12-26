import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../providers/register_provider.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/app_mark.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import 'widgets/email_field.dart';
import 'widgets/password_field.dart';

/// Ekran 2: Kayıt başvurusu (FR-02) ve sonrasındaki bilgi (FR-03).
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => RegisterProvider(context.read<AuthRepository>()),
    child: const _RegisterForm(),
  );
}

class _RegisterForm extends StatefulWidget {
  const _RegisterForm();

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<RegisterProvider>();
    final succeeded = await form.register(
      email: _email.text,
      password: _password.text,
    );
    if (!succeeded && mounted) showFormError(context, form.error);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<RegisterProvider>();
    final confirmation = form.confirmation;

    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt')),
      body: confirmation != null
          ? StatusMessage(
              icon: AppIcons.markEmailRead,
              message: confirmation,
              action: FilledButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Giriş ekranına dön'),
              ),
            )
          : Form(
              key: _formKey,
              child: FormBody(
                children: [
                  const GradientHeader(
                    title: 'Kayıt başvurusu',
                    subtitle:
                        'Başvuru için kurumda kayıtlı e-postanızı kullanın. '
                        'Hesabınız yönetici onayından sonra açılır.',
                    leading: AppMark(
                      color: ModulePalette.onGradient,
                      size: AppSizes.xxxl,
                    ),
                  ),
                  FormCard(
                    children: [
                      EmailField(
                        controller: _email,
                        errorText: form.fieldError('email'),
                        onChanged: (_) => form.clearError(),
                        validator: Validators.email,
                      ),
                      PasswordField(
                        controller: _password,
                        label: 'Parola',
                        autofillHint: AutofillHints.newPassword,
                        errorText: form.fieldError('password'),
                        onChanged: (_) => form.clearError(),
                        validator: Validators.newPassword,
                      ),
                      PasswordField(
                        controller: _repeat,
                        label: 'Parola tekrarı',
                        autofillHint: AutofillHints.newPassword,
                        onSubmitted: _submit,
                        validator: (value) =>
                            Validators.repeatedPassword(value, _password.text),
                      ),
                      SubmitButton(
                        form: form,
                        label: 'Başvuru yap',
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
