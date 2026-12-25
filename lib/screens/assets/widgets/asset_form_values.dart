import 'package:flutter/widgets.dart';

import '../../../core/formatters.dart';
import '../../../core/validators.dart';
import '../../../models/asset.dart';
import '../../../models/asset_category.dart';
import '../../../models/enums.dart';
import 'asset_spec_fields.dart';

/// Cihaz formunda girilenler; düzenlemede var olan kayıtla başlar.
class AssetFormValues {
  AssetFormValues(this.asset)
    : tag = TextEditingController(text: asset?.assetTag),
      brand = TextEditingController(text: asset?.brand),
      model = TextEditingController(text: asset?.model),
      serial = TextEditingController(text: asset?.serialNumber),
      notes = TextEditingController(text: asset?.notes),
      price = TextEditingController(
        text: switch (asset?.purchasePrice) {
          final price? => formatNumber(price),
          null => '',
        },
      ),
      departmentId = asset?.departmentId,
      condition = asset?.physicalCondition ?? PhysicalCondition.good,
      warrantyStart = asset?.warrantyStartDate,
      warrantyEnd = asset?.warrantyEndDate,
      specs = SpecFormValues(
        asset?.specType ?? SpecType.none,
        asset?.specs ?? const {},
      );

  /// Düzenlenen cihaz; eklemede null.
  final AssetDetail? asset;
  final TextEditingController tag;
  final TextEditingController brand;
  final TextEditingController model;
  final TextEditingController serial;
  final TextEditingController notes;
  final TextEditingController price;
  AssetCategory? _category;
  int? departmentId;
  PhysicalCondition condition;
  DateTime? warrantyStart;
  DateTime? warrantyEnd;
  SpecFormValues specs;

  /// Bakımdaki cihazın da sahibi olabilir; bu yüzden durumla değil zimmetle bakılır (iş kuralı 4).
  bool get isAssigned => asset?.activeAssignmentId != null;

  int get categoryId => asset?.categoryId ?? _category!.id;

  /// Türü farklı bir kategori seçilince önceki türün teknik alanları temizlenir.
  void selectCategory(AssetCategory category) {
    _category = category;
    if (category.specType == specs.type) return;
    final old = specs;
    specs = SpecFormValues(category.specType);
    // Eski alanlar bu karede hâlâ ekrandadır.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  AssetInput toInput() => AssetInput(
    assetTag: tag.text,
    brand: brand.text,
    model: model.text,
    serialNumber: serial.text,
    departmentId: departmentId,
    // Formda görünmez ama geri gönderilir; yoksa fatura bağı silinir (iş kuralı 6).
    purchaseId: asset?.purchaseId,
    physicalCondition: condition,
    purchasePrice: Validators.parseNumber(price.text),
    warrantyStartDate: warrantyStart,
    warrantyEndDate: warrantyEnd,
    notes: notes.text,
    specs: specs.toMap(),
  );

  void dispose() {
    for (final c in [tag, brand, model, serial, notes, price]) {
      c.dispose();
    }
    specs.dispose();
  }
}
