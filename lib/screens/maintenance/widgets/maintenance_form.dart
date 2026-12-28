import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_motion.dart';
import '../../../core/app_router.dart';
import '../../../core/app_theme.dart';
import '../../../core/maintenance_rules.dart';
import '../../../core/permissions.dart';
import '../../../core/validators.dart';
import '../../../models/enums.dart';
import '../../../models/maintenance.dart';
import '../../../providers/form_submit_provider.dart';
import '../../../repositories/asset_repository.dart';
import '../../../repositories/maintenance_repository.dart';
import '../../../repositories/ticket_repository.dart';
import '../../../widgets/asset_picker_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/date_field.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/picker_field.dart';
import '../../../widgets/section_card.dart';
import '../../home/home_content.dart';
import 'maintenance_assignee_sheet.dart';
import 'maintenance_errors.dart';
import 'maintenance_target_fields.dart';
import 'maintenance_work_fields.dart';

const _assetRetired = 'Emekli cihaza bakım planlanamaz';

/// Seçilen kaydın formda gösterilen kısmı.
typedef _Picked = ({int id, String label});

/// Bakım formunun alanları. [item] varsa düzenleme, yoksa yeni plan.
class MaintenanceForm extends StatefulWidget {
  const MaintenanceForm({
    super.key,
    required this.role,
    this.item,
    this.assetId,
    this.ticketId,
  });

  static const editTitle = 'Bakımı düzenle';

  final UserRole role;
  final MaintenanceItem? item;
  final int? assetId;
  final int? ticketId;

  @override
  State<MaintenanceForm> createState() => _MaintenanceFormState();
}

class _MaintenanceFormState extends State<MaintenanceForm> {
  final _formKey = GlobalKey<FormState>();
  late final _work = MaintenanceWorkValues(_item);
  late DateTime? _date = _item?.scheduledDate;
  late _Picked? _assignee = switch (_item?.assigneeId) {
    final id? => (id: id, label: _item?.assigneeName ?? '#$id'),
    null => null,
  };
  _Picked? _asset;
  MaintenanceType? _type;
  bool _isDirty = false;

  MaintenanceItem? get _item => widget.item;
  bool get _isPlan => _item == null;

  /// Talep yalnızca kendi cihazıyla bağlanır; başka cihaz seçilirse bağ kalkar.
  int? get _ticketId => _isPlan
      ? (_asset?.id == widget.assetId ? widget.ticketId : null)
      : _item!.ticketId;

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
      if (!canPlanMaintenance(widget.role, asset.status)) {
        showMessage(context, _assetRetired);
        return;
      }
      setState(
        () => _asset = (id: id, label: '${asset.title} (${asset.assetTag})'),
      );
    } on AppException {
      // Kullanıcı listeden seçer.
    }
  }

  @override
  void dispose() {
    _work.dispose();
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
    final picked = await showAssetPicker(
      context,
      repository: context.read<AssetRepository>(),
      inAllAssets: can(widget.role, AppAction.assetListAll),
      disabledReasonOf: (asset) =>
          canPlanMaintenance(widget.role, asset.status) ? null : _assetRetired,
    );
    if (picked == null || !mounted) return;
    _change(
      () => _asset = (
        id: picked.id,
        label: '${picked.title} (${picked.assetTag})',
      ),
    );
  }

  Future<void> _pickAssignee() async {
    final choice = await showMaintenanceAssigneeSheet(
      context,
      repository: context.read<TicketRepository>(),
      currentId: _assignee?.id,
    );
    if (choice == null || !mounted) return;
    _change(
      () => _assignee = switch (choice.staff) {
        final staff? => (id: staff.employeeId, label: staff.name),
        null => null,
      },
    );
  }

  /// Bugün, telefonun takvim günü.
  DateTime get _today => DateUtils.dateOnly(context.read<Clock>()());

  String? _validateDate(DateTime? date) {
    if (date == null) return 'Planlanan tarih zorunludur';
    return _isPlan && date.isBefore(_today)
        ? 'Planlanan tarih bugünden önce olamaz'
        : null;
  }

  Future<MaintenanceDetail> _send(MaintenanceRepository repository) =>
      switch (_item) {
        null => repository.plan(
          MaintenancePlanInput(
            assetId: _asset!.id,
            type: _type!,
            scheduledDate: _date!,
            assigneeId: _assignee?.id,
            ticketId: _ticketId,
            serviceProvider: _work.provider.text,
            description: _work.description.text,
          ),
        ),
        final item => repository.update(
          item.id,
          MaintenanceUpdateInput(
            scheduledDate: _date!,
            assigneeId: _assignee?.id,
            cost: Validators.parseNumber(_work.cost.text),
            coveredByWarranty: _work.coveredByWarranty,
            serviceProvider: _work.provider.text,
            description: _work.description.text,
            partsReplaced: _work.parts.text,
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
    final repository = context.read<MaintenanceRepository>();
    MaintenanceDetail? saved;
    final succeeded = await form.submit(
      () async => saved = await _send(repository),
    );
    if (!mounted) return;
    if (!succeeded) return _showConflict(form.error);
    showSuccessMessage(context, _isPlan ? 'Bakım planlandı' : 'Kaydedildi');
    if (_isPlan) {
      final item = saved!.item;
      // Formun yerine açılır: geri tuşu forma değil, gelinen ekrana döner.
      context.pushReplacement(
        AppRoutes.maintenance(item.id),
        extra: item.status.name,
      );
    } else {
      context.pop();
    }
  }

  /// Düzenlenirken kapanan kayıtta yapılacak iş kalmaz; detay güncel kaydı gösterir.
  Future<void> _showConflict(AppException? error) async {
    if (error?.type != AppErrorType.conflict) return;
    await showConflictDialog(context, error!.message);
    if (!_isPlan && mounted) context.pop(true);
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
    final formError = maintenanceFormError(form.error, isPlan: _isPlan);
    return PopScope(
      canPop: !_isDirty && !form.isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !form.isSubmitting) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isPlan ? 'Bakım planla' : MaintenanceForm.editTitle),
        ),
        body: Form(
          key: _formKey,
          child: FormBody(
            children: [
              _section('Cihaz ve tür', AppIcons.devices, [
                MaintenanceTargetFields(
                  item: _item,
                  form: form,
                  assetLabel: _asset?.label,
                  onPickAsset: _pickAsset,
                  type: _type,
                  onTypeChanged: (type) => _change(() => _type = type),
                  ticketId: _ticketId,
                ),
              ]),
              _section('Plan', AppIcons.event, [
                DateField(
                  label: 'Planlanan tarih',
                  isRequired: true,
                  initialValue: _date,
                  firstDate: _isPlan ? _today : null,
                  validator: _validateDate,
                  serverError: form.fieldError('scheduledDate'),
                  onChanged: (date) => _change(() => _date = date),
                ),
                PickerField(
                  label: 'Sorumlu',
                  value: _assignee?.label ?? 'Atanmamış',
                  serverError:
                      assigneeErrorOf(form.error) ??
                      form.fieldError('assignedToId'),
                  onPick: _pickAssignee,
                ),
              ]),
              _section('İş', AppIcons.build, [
                MaintenanceWorkFields(
                  fields: _work,
                  form: form,
                  showsResult: !_isPlan,
                  onChanged: _change,
                ),
              ]),
              if (formError != null)
                MessageBox(message: formError, isError: true),
              SubmitButton(
                form: form,
                label: _isPlan ? 'Bakımı planla' : 'Kaydet',
                onPressed: _submit,
              ),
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
        module: AppModule.maintenance,
        spacing: AppSizes.lg,
        children: children,
      );
}
