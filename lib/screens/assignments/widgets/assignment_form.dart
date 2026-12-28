import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_motion.dart';
import '../../../core/app_theme.dart';
import '../../../core/permissions.dart';
import '../../../models/assignment.dart';
import '../../../models/enums.dart';
import '../../../providers/form_submit_provider.dart';
import '../../../repositories/asset_repository.dart';
import '../../../repositories/assignment_repository.dart';
import '../../../repositories/employee_repository.dart';
import '../../../widgets/asset_picker_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/picker_field.dart';
import '../../../widgets/section_card.dart';
import 'assignment_errors.dart';
import 'assignment_condition_fields.dart';
import 'assignment_form_fields.dart';
import 'assignment_form_mode.dart';
import '../../../widgets/employee_picker_sheet.dart';

/// Seçilen kaydın formda gösterilen kısmı.
typedef _Picked = ({int id, String label});

class AssignmentForm extends StatefulWidget {
  const AssignmentForm({
    super.key,
    required this.mode,
    required this.role,
    this.assignment,
    this.assetId,
  });

  final AssignmentFormMode mode;
  final UserRole role;

  /// İade ve devirde kapanacak zimmet.
  final Assignment? assignment;

  /// Zimmetlemede seçili açılacak cihaz.
  final int? assetId;

  @override
  State<AssignmentForm> createState() => _AssignmentFormState();
}

class _AssignmentFormState extends State<AssignmentForm> {
  final _formKey = GlobalKey<FormState>();
  final _damage = TextEditingController();
  final _notes = TextEditingController();
  _Picked? _asset;
  _Picked? _employee;
  PhysicalCondition? _condition;
  bool _markFaulty = false;
  bool _isDirty = false;

  AssignmentFormMode get _mode => widget.mode;
  bool get _isAssign => _mode == AssignmentFormMode.assign;

  @override
  void initState() {
    super.initState();
    _loadAsset();
  }

  /// Cihaz gelmezse alan boş kalır, listeden seçilir.
  Future<void> _loadAsset() async {
    final id = widget.assetId;
    if (id == null) return;
    try {
      final asset = await context.read<AssetRepository>().fetchAsset(id);
      if (!mounted || _asset != null) return;
      if (!canAssignAsset(widget.role, asset.status, asset.departmentId)) {
        showMessage(context, assetNotAssignable);
        return;
      }
      setState(() {
        _asset = (id: id, label: '${asset.title} (${asset.assetTag})');
        _condition ??= asset.physicalCondition;
      });
    } on AppException {
      // Kullanıcı listeden seçer.
    }
  }

  @override
  void dispose() {
    _damage.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _change([VoidCallback? update]) {
    context.read<FormSubmitProvider>().clearError();
    setState(() {
      update?.call();
      _isDirty = true;
    });
  }

  Future<void> _pickAsset() async {
    final picked = await showAvailableAssetPicker(
      context,
      repository: context.read<AssetRepository>(),
    );
    if (picked == null || !mounted) return;
    _change(() {
      _asset = (id: picked.id, label: '${picked.title} (${picked.assetTag})');
      // Cihazın bugünkü durumu hazır gelir; kullanıcı değiştirebilir.
      _condition = picked.physicalCondition;
    });
  }

  Future<void> _pickEmployee() async {
    final picked = await showEmployeePicker(
      context,
      load: context.read<EmployeeRepository>().fetchActive,
      holderId: widget.assignment?.employeeId,
    );
    if (picked == null || !mounted) return;
    _change(() => _employee = (id: picked.id, label: picked.fullName));
  }

  Future<Assignment> _send(AssignmentRepository repository) => switch (_mode) {
    AssignmentFormMode.assign => repository.assign(
      AssignInput(
        assetId: _asset!.id,
        employeeId: _employee!.id,
        condition: _condition!,
        notes: _notes.text,
      ),
    ),
    AssignmentFormMode.giveBack => repository.returnAsset(
      widget.assignment!.id,
      ReturnInput(
        condition: _condition!,
        damageDescription: _damage.text,
        markFaulty: _markFaulty,
      ),
    ),
    AssignmentFormMode.transfer => repository.transfer(
      widget.assignment!.id,
      TransferInput(
        newEmployeeId: _employee!.id,
        condition: _condition!,
        damageDescription: _damage.text,
      ),
    ),
  };

  Future<void> _submit() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      // Düğme en alttadır: ilk hatalı alan görünür yapılır.
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: AppMotion.of(context, AppMotion.short),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final repository = context.read<AssignmentRepository>();
    Assignment? saved;
    final succeeded = await form.submit(
      () async => saved = await _send(repository),
    );
    if (!mounted) return;
    succeeded ? _finish(saved!) : await _showError(form.error);
  }

  void _finish(Assignment saved) {
    showSuccessMessage(context, _mode.successMessage(saved));
    if (_isAssign) {
      // Formun yerine açılır: geri tuşu forma değil, gelinen ekrana döner.
      context.pushReplacement(
        '${AppSection.assignments.route}/${saved.id}',
        extra: saved.state.name,
      );
    } else {
      context.pop(AssignmentFormResult.saved(saved));
    }
  }

  /// Hata yoksa gönderim zaten sürüyordur (çift dokunma). Alan hataları alanın altında görünür.
  Future<void> _showError(AppException? error) async {
    if (error == null ||
        error.type == AppErrorType.sessionExpired ||
        error.fieldErrors.isNotEmpty) {
      return;
    }
    if (error.type == AppErrorType.network) {
      return showMessage(context, '${error.message} $maybeSaved');
    }
    if (error.type != AppErrorType.conflict) {
      // Bu mesaj da ham durum adı içerir ("DAMAGED").
      final isDamage = error.message.contains('DAMAGED');
      return showMessage(context, isDamage ? damageRequired : error.message);
    }
    final conflict = assignmentConflictOf(error, isAssign: _isAssign);
    if (conflict.isAssetUnavailable && _isAssign) {
      setState(() => _asset = null);
    }
    await showConflictDialog(context, conflict.message);
    // Kapanan zimmette yapılacak iş kalmaz; açan ekran güncel kaydı gösterir.
    if (conflict.closesForm && mounted) {
      context.pop(const AssignmentFormResult.outdated());
    }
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
    final assignment = widget.assignment;
    final employeeLabel = _isAssign ? 'Çalışan' : 'Yeni çalışan';
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !form.isSubmitting) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_mode.title)),
        body: Form(
          key: _formKey,
          child: FormBody(
            children: [
              if (assignment != null)
                CurrentAssignmentCard(assignment: assignment),
              if (_mode != AssignmentFormMode.giveBack)
                _section(
                  _isAssign ? 'Cihaz ve çalışan' : 'Yeni sahibi',
                  AppIcons.assignmentInd,
                  [
                    if (_isAssign)
                      PickerField(
                        label: 'Cihaz',
                        value: _asset?.label,
                        emptyError: 'Cihaz zorunludur',
                        serverError: form.fieldError('assetId'),
                        onPick: _pickAsset,
                      ),
                    PickerField(
                      label: employeeLabel,
                      value: _employee?.label,
                      emptyError: '$employeeLabel zorunludur',
                      serverError: form.fieldError(
                        _isAssign ? 'employeeId' : 'newEmployeeId',
                      ),
                      onPick: _pickEmployee,
                    ),
                  ],
                ),
              _section('Fiziksel durum', AppIcons.info, [
                AssignmentConditionFields(
                  mode: _mode,
                  condition: _condition,
                  onConditionChanged: (value) =>
                      _change(() => _condition = value),
                  notes: _notes,
                  damage: _damage,
                  onTextChanged: _change,
                  fieldError: form.fieldError,
                  markFaulty: _markFaulty,
                  // Yalnızca "Zimmetli" cihazda: bakımdakinde backend isteği sessizce atlar
                  // (iş kuralı 6).
                  onMarkFaultyChanged:
                      _mode == AssignmentFormMode.giveBack &&
                          assignment!.assetStatus == AssetStatus.assigned
                      ? (value) => _change(() => _markFaulty = value)
                      : null,
                ),
              ]),
              MessageBox(message: _mode.warning),
              SubmitButton(form: form, label: _mode.button, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _section(String title, IconData icon, List<Widget> children) =>
      SectionCard(
        title: title,
        icon: icon,
        module: AppModule.assignments,
        spacing: AppSizes.lg,
        children: children,
      );
}
