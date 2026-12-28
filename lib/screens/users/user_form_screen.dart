import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_router.dart';
import '../../core/validators.dart';
import '../../models/employee.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/employee_repository.dart';
import '../../repositories/user_repository.dart';
import '../../widgets/choice_field.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/employee_picker_sheet.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/password_field.dart';
import '../../widgets/picker_field.dart';

/// Ekran 19: Kayıtlı çalışana geçici parolayla hesap açma (FR-52).
class UserFormScreen extends StatelessWidget {
  const UserFormScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => FormSubmitProvider(),
    child: const _UserForm(),
  );
}

class _UserForm extends StatefulWidget {
  const _UserForm();

  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  EmployeeOption? _employee;
  UserRole? _role;
  bool _isDirty = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _change([VoidCallback? update]) {
    context.read<FormSubmitProvider>().clearError();
    setState(() {
      update?.call();
      _isDirty = true;
    });
  }

  /// Hesabı olmayan aktif çalışanlar. Panel her açılışta yeniden okur.
  Future<List<EmployeeOption>> _loadCandidates() async {
    final employeeRepository = context.read<EmployeeRepository>();
    final users = await context.read<UserRepository>().fetchAll();
    final employees = await employeeRepository.fetchActive();
    final taken = {for (final user in users) user.employeeId};
    return [
      for (final employee in employees)
        if (!taken.contains(employee.id)) employee,
    ];
  }

  Future<void> _pickEmployee() async {
    final picked = await showEmployeePicker(
      context,
      load: _loadCandidates,
      emptyText: 'Hesabı olmayan aktif çalışan yok',
      module: AppModule.management,
    );
    if (picked != null && mounted) _change(() => _employee = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final users = context.read<UserRepository>();
    User? created;
    final succeeded = await form.submit(
      () async => created = await users.create(
        employeeId: _employee!.id,
        role: _role!,
        temporaryPassword: _password.text,
      ),
    );
    if (!mounted) return;
    if (!succeeded) return _showConflict(form.error);
    _password.clear();
    showSuccessMessage(context, 'Hesap açıldı');
    // Formun yerine açılır: geri tuşu forma değil, listeye döner.
    context.pushReplacement(AppRoutes.user(created!.id));
  }

  /// Seçilen çalışan bu sırada hesap almış veya pasife alınmış; yeniden seçilir.
  Future<void> _showConflict(AppException? error) async {
    if (error?.type != AppErrorType.conflict) return;
    await showConflictDialog(context, error!.message);
    if (mounted) _change(() => _employee = null);
  }

  Future<void> _confirmLeave() async {
    final leave = await showConfirmDialog(
      context,
      title: 'Değişiklikler kaybolacak',
      message: 'Kaydetmeden çıkarsanız girdiğiniz bilgiler silinir.',
      confirmLabel: 'Çık',
      isDestructive: true,
    );
    if (leave && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final employee = _employee;
    final error = form.error;
    final formError =
        error == null ||
            error.fieldErrors.isNotEmpty ||
            error.type == AppErrorType.conflict ||
            error.type == AppErrorType.sessionExpired
        ? null
        : error.message;
    return PopScope(
      canPop: !_isDirty && !form.isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !form.isSubmitting) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Hesap aç')),
        body: Form(
          key: _formKey,
          child: FormBody(
            children: [
              FormCard(
                children: [
                  PickerField(
                    label: 'Çalışan',
                    value: employee == null
                        ? null
                        : '${employee.fullName} · ${employee.departmentName}',
                    emptyError: 'Çalışan zorunludur',
                    serverError: form.fieldError('employeeId'),
                    onPick: _pickEmployee,
                  ),
                  ChoiceField<UserRole>(
                    label: 'Rol',
                    options: UserRole.values,
                    value: _role,
                    emptyError: 'Rol zorunludur',
                    serverError: form.fieldError('role'),
                    onChanged: (role) => _change(() => _role = role),
                  ),
                  PasswordField(
                    controller: _password,
                    label: 'Geçici parola',
                    autofillHint: AutofillHints.newPassword,
                    errorText: form.fieldError('temporaryPassword'),
                    onChanged: (_) => _change(),
                    onSubmitted: _submit,
                    validator: Validators.newPassword,
                  ),
                  Text(
                    'Bu parolayı kişiye siz iletin. İlk girişte değiştirmesi '
                    'istenir.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              if (formError != null)
                MessageBox(message: formError, isError: true),
              SubmitButton(form: form, label: 'Hesabı aç', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
