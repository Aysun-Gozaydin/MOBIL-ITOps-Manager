import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/validators.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_detail_provider.dart';
import '../../../providers/form_submit_provider.dart';
import '../../../repositories/asset_repository.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';

/// "Konum değiştir" düğmesi ve formu; yalnızca ADMIN (FR-20). Emekli cihazda kapalıdır.
class AssetLocationAction extends StatelessWidget {
  const AssetLocationAction({super.key});

  Future<void> _change(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final result = await showDialog<_LocationResult>(
      context: context,
      builder: (context) => ChangeNotifierProvider(
        create: (_) => FormSubmitProvider(),
        child: _LocationDialog(assetId: detail.assetId),
      ),
    );
    if (result == null || !context.mounted) return;
    final conflict = result.conflict;
    if (conflict == null) {
      showSuccessMessage(context, 'Kaydedildi');
    } else {
      await showConflictDialog(context, conflict.message);
    }
    final error = await detail.refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  @override
  Widget build(BuildContext context) {
    final isRetired = context.select<AssetDetailProvider, bool>(
      (detail) => detail.asset!.status == AssetStatus.retired,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.xs,
      children: [
        OutlinedButton.icon(
          onPressed: isRetired ? null : () => _change(context),
          icon: const Icon(AppIcons.editLocationAlt),
          label: const Text('Konum değiştir'),
        ),
        if (isRetired)
          Text(
            'Emekli cihazın konumu değiştirilemez',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

/// Form kapandı: kaydedildi ya da cihaz bu sırada değişmiş ([conflict]).
class _LocationResult {
  const _LocationResult([this.conflict]);

  final AppException? conflict;
}

class _LocationDialog extends StatefulWidget {
  const _LocationDialog({required this.assetId});

  final int assetId;

  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _room = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    for (final c in [_building, _floor, _room, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final form = context.read<FormSubmitProvider>();
    final repository = context.read<AssetRepository>();
    final succeeded = await form.submit(
      () => repository.addLocation(
        widget.assetId,
        building: _building.text,
        floor: _floor.text,
        room: _room.text,
        note: _note.text,
      ),
    );
    if (!mounted) return;
    if (succeeded) {
      Navigator.pop(context, const _LocationResult());
    } else if (form.error?.type == AppErrorType.conflict) {
      Navigator.pop(context, _LocationResult(form.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final error = form.error;
    // Kaydederken kapanmaz; yoksa sonuç gösterilemez ve detay eski kalırdı.
    return PopScope(
      canPop: !form.isSubmitting,
      child: AlertDialog(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxDialogWidth),
        scrollable: true,
        title: const Text('Konum değiştir'),
        content: Form(
          key: _formKey,
          child: SizedBox(
            // Yoksa kutu başlığın genişliğine kadar daralır.
            width: AppSizes.maxDialogWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.lg,
              children: [
                _field(
                  form,
                  _building,
                  'Bina *',
                  'building',
                  (v) =>
                      Validators.required(v, 'Bina zorunludur') ??
                      Validators.maxLength(
                        v,
                        100,
                        'Bina en fazla 100 karakter',
                      ),
                ),
                _field(
                  form,
                  _floor,
                  'Kat',
                  'floor',
                  (v) =>
                      Validators.maxLength(v, 20, 'Kat en fazla 20 karakter'),
                ),
                _field(
                  form,
                  _room,
                  'Oda',
                  'room',
                  (v) =>
                      Validators.maxLength(v, 50, 'Oda en fazla 50 karakter'),
                ),
                _field(
                  form,
                  _note,
                  'Not',
                  'note',
                  (v) =>
                      Validators.maxLength(v, 255, 'Not en fazla 255 karakter'),
                ),
                // SnackBar diyaloğun arkasında kalırdı.
                if (error != null &&
                    error.fieldErrors.isEmpty &&
                    error.type != AppErrorType.conflict)
                  MessageBox(message: error.message, isError: true),
                SubmitButton(form: form, label: 'Kaydet', onPressed: _submit),
                TextButton(
                  onPressed: form.isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Vazgeç'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    FormSubmitProvider form,
    TextEditingController controller,
    String label,
    String field,
    FormFieldValidator<String> validator,
  ) => TextFormField(
    controller: controller,
    validator: validator,
    textInputAction: TextInputAction.next,
    onChanged: (_) => form.clearError(),
    decoration: InputDecoration(
      labelText: label,
      errorText: form.fieldError(field),
      errorMaxLines: 2,
    ),
  );
}
