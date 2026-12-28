import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_menu.dart';
import '../../core/app_motion.dart';
import '../../core/permissions.dart';
import '../../models/asset.dart';
import '../../providers/asset_form_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/department_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_widgets.dart';
import 'widgets/asset_form_fields.dart';
import 'widgets/asset_form_values.dart';

/// Ekran 7: Cihaz ekleme ([assetId] yok) ve düzenleme (FR-17, FR-18).
class AssetFormScreen extends StatelessWidget {
  const AssetFormScreen({super.key, this.assetId});

  final int? assetId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => AssetFormProvider(
      assets: context.read<AssetRepository>(),
      categoryRepo: context.read<CategoryRepository>(),
      departments: context.read<DepartmentRepository>(),
      assetId: assetId,
    )..load(),
    child: Scaffold(
      appBar: AppBar(
        title: Text(assetId == null ? 'Cihaz ekle' : 'Cihazı düzenle'),
      ),
      body: Consumer<AssetFormProvider>(
        builder: (context, form, _) => AsyncView(
          status: form.loadStatus,
          error: form.loadError,
          onRetry: form.load,
          emptyMessage: 'Önce kategori tanımlanmalı',
          builder: (context) => _AssetForm(asset: form.asset),
        ),
      ),
    ),
  );
}

class _AssetForm extends StatefulWidget {
  const _AssetForm({required this.asset});

  final AssetDetail? asset;

  @override
  State<_AssetForm> createState() => _AssetFormState();
}

class _AssetFormState extends State<_AssetForm> {
  final _formKey = GlobalKey<FormState>();
  late final _values = AssetFormValues(widget.asset);
  bool _isDirty = false;

  @override
  void dispose() {
    _values.dispose();
    super.dispose();
  }

  void _changed() {
    context.read<AssetFormProvider>().clearError();
    setState(() => _isDirty = true);
  }

  Future<void> _submit() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      // Form uzundur: ilk hatalı alan görünür yapılır.
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: AppMotion.of(context, AppMotion.short),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final form = context.read<AssetFormProvider>();
    final succeeded = await form.save(
      _values.toInput(),
      categoryId: _values.categoryId,
    );
    if (!mounted) return;
    if (!succeeded) return _showError(form.error);
    showSuccessMessage(context, 'Kaydedildi');
    final saved = form.saved!;
    if (widget.asset == null) {
      context.pushReplacement('${AppSection.assets.route}/${saved.id}');
    } else {
      context.pop(saved);
    }
  }

  /// Hata ne olursa olsun form açık kalır, girilenler korunur.
  /// Hata yoksa gönderim zaten sürüyordur (çift dokunma), yapılacak bir şey yoktur.
  void _showError(AppException? error) {
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (error.type == AppErrorType.conflict) {
      showConflictDialog(context, error.message);
    } else {
      showFormError(context, error);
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
    final form = context.watch<AssetFormProvider>();
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Form(
        key: _formKey,
        child: FormBody(
          children: [
            AssetFormFields(form: form, values: _values, onChanged: _changed),
            SubmitButton(form: form, label: 'Kaydet', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
