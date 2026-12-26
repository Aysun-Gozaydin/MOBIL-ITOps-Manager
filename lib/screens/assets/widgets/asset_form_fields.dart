import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/validators.dart';
import '../../../models/asset_category.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_form_provider.dart';
import '../../../widgets/date_field.dart';
import '../../../widgets/section_card.dart';
import 'asset_form_values.dart';
import 'asset_spec_fields.dart';

/// Cihaz formunun alanları; kurallar ve mesajlar docs/modules/assets.md "Form kuralları".
class AssetFormFields extends StatelessWidget {
  const AssetFormFields({
    super.key,
    required this.form,
    required this.values,
    required this.onChanged,
  });

  final AssetFormProvider form;
  final AssetFormValues values;

  /// Her değişiklikte çağrılır: eski hata kalkar, form "değişti" sayılır.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: [
      _section('Kimlik', AppIcons.info, [
        _text(
          values.tag,
          'Demirbaş etiketi *',
          'assetTag',
          (v) =>
              Validators.required(v, 'Demirbaş etiketi zorunludur') ??
              Validators.maxLength(v, 30, 'Etiket en fazla 30 karakter'),
        ),
        if (values.asset case final asset?)
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Kategori',
              helperText: 'Kategori sonradan değiştirilemez',
            ),
            child: Text(asset.categoryName),
          )
        else
          DropdownButtonFormField<AssetCategory>(
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Kategori *',
              errorText: form.fieldError('categoryId'),
            ),
            items: [
              for (final category in form.categories)
                DropdownMenuItem(value: category, child: Text(category.name)),
            ],
            validator: (v) => v == null ? 'Kategori zorunludur' : null,
            onChanged: (category) {
              values.selectCategory(category!);
              onChanged();
            },
          ),
        _text(
          values.brand,
          'Marka *',
          'brand',
          (v) =>
              Validators.required(v, 'Marka zorunludur') ??
              Validators.maxLength(v, 100, 'Marka en fazla 100 karakter'),
        ),
        _text(
          values.model,
          'Model *',
          'model',
          (v) =>
              Validators.required(v, 'Model zorunludur') ??
              Validators.maxLength(v, 100, 'Model en fazla 100 karakter'),
        ),
        _text(
          values.serial,
          'Seri numarası',
          'serialNumber',
          (v) => Validators.maxLength(
            v,
            100,
            'Seri numarası en fazla 100 karakter',
          ),
        ),
        DropdownButtonFormField<PhysicalCondition>(
          isExpanded: true,
          initialValue: values.condition,
          decoration: const InputDecoration(labelText: 'Fiziksel durum *'),
          items: [
            for (final condition in PhysicalCondition.values)
              DropdownMenuItem(value: condition, child: Text(condition.label)),
          ],
          onChanged: (value) {
            values.condition = value!;
            onChanged();
          },
        ),
        DropdownButtonFormField<int?>(
          isExpanded: true,
          initialValue: values.departmentId,
          decoration: InputDecoration(
            labelText: 'Ortak kullanan departman',
            helperText: values.isAssigned
                ? 'Zimmetli cihaz departmana verilemez; önce iade alınmalı'
                : null,
            helperMaxLines: 3,
            errorText: form.fieldError('departmentId'),
          ),
          items: [
            const DropdownMenuItem(child: Text('Yok')),
            for (final department in form.departments)
              DropdownMenuItem(
                value: department.id,
                child: Text(
                  department.active
                      ? department.name
                      : '${department.name} (pasif)',
                ),
              ),
          ],
          onChanged: values.isAssigned
              ? null
              : (value) {
                  values.departmentId = value;
                  onChanged();
                },
        ),
      ]),
      _section('Garanti ve fiyat', AppIcons.verifiedUser, [
        DateField(
          label: 'Garanti başlangıcı',
          initialValue: values.warrantyStart,
          onChanged: (value) {
            values.warrantyStart = value;
            onChanged();
          },
        ),
        DateField(
          label: 'Garanti bitişi',
          initialValue: values.warrantyEnd,
          validator: (_) =>
              Validators.warranty(values.warrantyStart, values.warrantyEnd),
          onChanged: (value) {
            values.warrantyEnd = value;
            onChanged();
          },
        ),
        _text(
          values.price,
          'Fiyat',
          'purchasePrice',
          (v) => Validators.decimal(
            v,
            min: 0,
            minMessage: 'Fiyat negatif olamaz',
            integerDigits: 10,
            fractionDigits: 2,
            digitsMessage: 'Fiyat en fazla 10 basamak ve 2 ondalık olabilir',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          suffixText: '₺',
        ),
      ]),
      if (values.specs.fields.isNotEmpty)
        _section('Teknik özellik', AppIcons.devices, [
          AssetSpecFields(
            // Kategori türü değişince alanlar baştan kurulur.
            key: ObjectKey(values.specs),
            values: values.specs,
            fieldError: form.fieldError,
            onChanged: onChanged,
          ),
        ]),
      _section('Notlar', AppIcons.edit, [
        _text(
          values.notes,
          'Notlar',
          'notes',
          null,
          helperText: 'Cihazın sahibi bu notu görebilir',
          maxLines: 4,
        ),
      ]),
    ],
  );

  Widget _section(String title, IconData icon, List<Widget> children) =>
      SectionCard(
        title: title,
        icon: icon,
        module: AppModule.assets,
        spacing: AppSizes.lg,
        children: children,
      );

  Widget _text(
    TextEditingController controller,
    String label,
    String field,
    FormFieldValidator<String>? validator, {
    TextInputType? keyboardType,
    String? suffixText,
    String? helperText,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    maxLines: maxLines,
    textInputAction: maxLines == 1 ? TextInputAction.next : null,
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffixText,
      helperText: helperText,
      errorText: form.fieldError(field),
      errorMaxLines: 3,
    ),
  );
}
