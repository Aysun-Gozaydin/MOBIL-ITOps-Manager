import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_menu.dart';
import '../../core/catalog_errors.dart';
import '../../core/permissions.dart';
import '../../core/text_search.dart';
import '../../core/validators.dart';
import '../../models/asset_category.dart';
import '../../models/enums.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/category_repository.dart';
import '../../widgets/choice_field.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/record_loader.dart';
import '../../widgets/unsaved_changes_scope.dart';

typedef _FormData = ({AssetCategory? item, List<AssetCategory> others});

/// Ekran 24: Kategori ekleme ve düzenleme (FR-56).
class CategoryFormScreen extends StatelessWidget {
  const CategoryFormScreen({super.key, this.id});

  /// Eklemede null.
  final int? id;

  /// Tek kategori ucu yoktur; benzer ad kontrolü için de bütün liste gerekir.
  Future<_FormData?> _load(CategoryRepository repository) async {
    final all = await repository.fetchAll();
    final item = all.where((c) => c.id == id).firstOrNull;
    if (id != null && item == null) return null;
    return (item: item, others: [...all.where((c) => c.id != id)]);
  }

  @override
  Widget build(BuildContext context) {
    final title = id == null ? 'Kategori ekle' : 'Kategoriyi düzenle';
    return RecordLoader<_FormData>(
      title: title,
      load: () => _load(context.read<CategoryRepository>()),
      notFoundMessage: 'Kategori bulunamadı',
      fallbackRoute: AppSection.categories.route,
      builder: (data) => ChangeNotifierProvider(
        create: (_) => FormSubmitProvider(),
        child: _CategoryForm(title: title, data: data),
      ),
    );
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({required this.title, required this.data});

  final String title;
  final _FormData data;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  static const _maxName = 100;

  final _formKey = GlobalKey<FormState>();
  late final AssetCategory? _item = widget.data.item;
  late final _name = TextEditingController(text: _item?.name);
  late final _interval = TextEditingController(
    text: _item?.maintenanceIntervalDays?.toString(),
  );
  late SpecType? _specType = _item?.specType;
  bool _isDirty = false;

  @override
  void dispose() {
    _name.dispose();
    _interval.dispose();
    super.dispose();
  }

  void _change([VoidCallback? update]) {
    context.read<FormSubmitProvider>().clearError();
    setState(() {
      update?.call();
      _isDirty = true;
    });
  }

  String? _validateName(String? value) =>
      Validators.required(value, 'Kategori adı zorunludur') ??
      Validators.maxLength(value, _maxName, 'Ad en fazla $_maxName karakter') ??
      (widget.data.others.any((c) => isSameName(c.name, value!))
          ? 'Bu isimde bir kategori zaten var'
          : null);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final repository = context.read<CategoryRepository>();
    final input = (
      name: _name.text,
      specType: _specType!,
      maintenanceIntervalDays: Validators.parseNumber(_interval.text)?.toInt(),
    );
    final id = _item?.id;
    final succeeded = await form.submit(
      () =>
          id == null ? repository.create(input) : repository.update(id, input),
    );
    if (!succeeded || !mounted) return;
    showSuccessMessage(context, id == null ? 'Kategori eklendi' : 'Kaydedildi');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final small = Theme.of(context).textTheme.bodySmall;
    final formError = catalogFormError(form.error, isNew: _item == null);
    return UnsavedChangesScope(
      isDirty: _isDirty,
      isBusy: form.isSubmitting,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Form(
          key: _formKey,
          child: FormBody(
            children: [
              FormCard(
                children: [
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _change(),
                    validator: _validateName,
                    decoration: InputDecoration(
                      labelText: 'Ad *',
                      errorText:
                          nameConflictOf(form.error) ?? form.fieldError('name'),
                      errorMaxLines: 3,
                    ),
                  ),
                  _specTypeField(form),
                  TextFormField(
                    controller: _interval,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _change(),
                    validator: (value) => Validators.positiveInteger(
                      value,
                      'Bakım aralığı pozitif olmalı',
                    ),
                    decoration: InputDecoration(
                      labelText: 'Bakım aralığı (gün)',
                      helperText: 'Boş bırakılırsa periyodik bakım yok',
                      helperMaxLines: 3,
                      errorText: form.fieldError('maintenanceIntervalDays'),
                      errorMaxLines: 3,
                    ),
                  ),
                  Text(
                    _item == null
                        ? 'Kategori sonradan silinemez.'
                        : 'Bu kategorideki bütün cihazların bakım ihtiyacı '
                              'yeniden hesaplanır.',
                    style: small,
                  ),
                ],
              ),
              if (formError != null)
                MessageBox(message: formError, isError: true),
              SubmitButton(
                form: form,
                label: _item == null ? 'Kategori ekle' : 'Kaydet',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// İçinde cihaz varken tür kilitlidir: teknik alanlar türe göre saklanır (iş kuralı 1).
  Widget _specTypeField(FormSubmitProvider form) {
    const label = 'Teknik özellik türü';
    final count = _item?.assetCount ?? 0;
    if (count > 0) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: false,
          helperText: '$count cihaz olduğu için değiştirilemez',
          // Kapalı alanın soluk rengi nedeni okunmaz kılar.
          helperStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          helperMaxLines: 3,
        ),
        child: Text(_specType!.label),
      );
    }
    return ChoiceField<SpecType>(
      label: label,
      options: SpecType.values,
      value: _specType,
      emptyError: 'Teknik özellik türü zorunludur',
      serverError: form.fieldError('specType'),
      onChanged: (type) => _change(() => _specType = type),
    );
  }
}
