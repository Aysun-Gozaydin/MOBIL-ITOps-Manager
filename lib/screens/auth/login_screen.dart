import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_info.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/form_submit_provider.dart';
import '../../widgets/app_mark.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import 'widgets/email_field.dart';
import 'widgets/password_field.dart';

/// Ekran 1: Giriş (FR-01, FR-07). Başarılı girişten sonra yönlendirmeyi router yapar.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => FormSubmitProvider(),
    child: const _LoginForm(),
  );
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final auth = context.read<AuthProvider>();
    final succeeded = await form.submit(
      () => auth.login(email: _email.text, password: _password.text),
    );
    if (succeeded || !mounted) return;
    if (form.error?.type == AppErrorType.unauthorized) {
      _password.clear(); // mesaj formun içinde gösterilir
    } else {
      showFormError(context, form.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final sessionMessage = context.select<AuthProvider, String?>(
      (auth) => auth.sessionMessage,
    );
    final error = form.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Giriş')),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: FormBody(
            children: [
              const GradientHeader(
                title: AppInfo.name,
                subtitle: 'Kurum hesabınızla giriş yapın',
                leading: AppMark(
                  color: ModulePalette.onGradient,
                  size: AppSizes.xxxl,
                ),
              ),
              if (sessionMessage != null) MessageBox(message: sessionMessage),
              if (error?.type == AppErrorType.unauthorized)
                MessageBox(message: error!.message, isError: true),
              FormCard(
                children: [
                  EmailField(
                    controller: _email,
                    errorText: form.fieldError('email'),
                    onChanged: (_) => form.clearError(),
                    validator: (value) =>
                        Validators.required(value, 'E-posta zorunludur'),
                  ),
                  PasswordField(
                    controller: _password,
                    label: 'Parola',
                    errorText: form.fieldError('password'),
                    onChanged: (_) => form.clearError(),
                    onSubmitted: _submit,
                    validator: (value) => value == null || value.isEmpty
                        ? 'Parola zorunludur'
                        : null,
                  ),
                  SubmitButton(
                    form: form,
                    label: 'Giriş yap',
                    onPressed: _submit,
                  ),
                ],
              ),
              TextButton(
                onPressed: form.isSubmitting
                    ? null
                    : () => context.push(AppRoutes.register),
                child: const Text('Hesabım yok, kayıt ol'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
