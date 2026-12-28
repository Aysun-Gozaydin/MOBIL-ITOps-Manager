import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_menu.dart';
import '../../core/catalog_errors.dart';
import '../../core/permissions.dart';
import '../../core/text_search.dart';
import '../../core/validators.dart';
import '../../models/department.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/department_repository.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/record_loader.dart';
import '../../widgets/unsaved_changes_scope.dart';
import 'widgets/department_status_card.dart';

typedef _FormData = ({Department? item, List<Department> others});

/// Ekran 26: Departman ekleme ve düzenleme, pasife alma ve açma (FR-58, FR-59).
class DepartmentFormScreen extends StatelessWidget {
  const DepartmentFormScreen({super.key, this.id});

  /// Eklemede null.
  final int? id;

  /// Benzer ad kontrolü için bütün liste gerekir.
  Future<_FormData?> _load(DepartmentRepository repository) async {
    final all = await repository.fetchAll();
    final item = all.where((d) => d.id == id).firstOrNull;
    if (id != null && item == null) return null;
    return (item: item, others: [...all.where((d) => d.id != id)]);
  }

  @override
  Widget build(BuildContext context) {
    final title = id == null ? 'Departman ekle' : 'Departmanı düzenle';
    return RecordLoader<_FormData>(
      title: title,
      load: () => _load(context.read<DepartmentRepository>()),
      notFoundMessage: 'Departman bulunamadı',
      fallbackRoute: AppSection.departments.route,
      builder: (data) => ChangeNotifierProvider(
        create: (_) => FormSubmitProvider(),
        child: _DepartmentForm(title: title, data: data),
      ),
    );
  }
}

class _DepartmentForm extends StatefulWidget {
  const _DepartmentForm({required this.title, required this.data});

  final String title;
  final _FormData data;

  @override
  State<_DepartmentForm> createState() => _DepartmentFormState();
}

class _DepartmentFormState extends State<_DepartmentForm> {
  static const _maxName = 100;
  static const _maxDescription = 255;

  final _formKey = GlobalKey<FormState>();
  late final Department? _item = widget.data.item;
  late final _name = TextEditingController(text: _item?.name);
  late final _description = TextEditingController(text: _item?.description);
  bool _isDirty = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _change() {
    context.read<FormSubmitProvider>().clearError();
    setState(() => _isDirty = true);
  }

  String? _validateName(String? value) =>
      Validators.required(value, 'Departman adı zorunludur') ??
      Validators.maxLength(
        value,
        _maxName,
        'Departman adı en fazla $_maxName karakter',
      ) ??
      (widget.data.others.any((d) => isSameName(d.name, value!))
          ? 'Bu isimde bir departman zaten var'
          : null);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final repository = context.read<DepartmentRepository>();
    final id = _item?.id;
    final succeeded = await form.submit(
      () => id == null
          ? repository.create(_name.text, _description.text)
          : repository.update(id, _name.text, _description.text),
    );
    if (!succeeded || !mounted) return;
    showSuccessMessage(
      context,
      id == null ? 'Departman eklendi' : 'Kaydedildi',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final item = _item;
    final formError = catalogFormError(form.error, isNew: item == null);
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
                  TextFormField(
                    controller: _description,
                    minLines: 2,
                    maxLines: 5,
                    onChanged: (_) => _change(),
                    validator: (value) => Validators.maxLength(
                      value,
                      _maxDescription,
                      'Açıklama en fazla $_maxDescription karakter',
                    ),
                    decoration: InputDecoration(
                      labelText: 'Açıklama',
                      alignLabelWithHint: true,
                      errorText: form.fieldError('description'),
                      errorMaxLines: 3,
                    ),
                  ),
                  Text(
                    'Departman değişiklikleri denetim kaydına yazılmaz.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              if (formError != null)
                MessageBox(message: formError, isError: true),
              SubmitButton(
                form: form,
                label: item == null ? 'Departman ekle' : 'Kaydet',
                onPressed: _submit,
              ),
              if (item != null) DepartmentStatusCard(department: item),
            ],
          ),
        ),
      ),
    );
  }
}
