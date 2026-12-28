import 'enums.dart';

/// Cihaz kategorisi: `GET /asset-categories`.
class AssetCategory {
  const AssetCategory({
    required this.id,
    required this.name,
    required this.specType,
    required this.assetCount,
    this.maintenanceIntervalDays,
  });

  factory AssetCategory.fromJson(Map<String, dynamic> json) => AssetCategory(
    id: (json['categoryId'] as num).toInt(),
    name: json['name'] as String,
    specType: enumFromApi(SpecType.values, json['specType']),
    assetCount: (json['assetCount'] as num).toInt(),
    maintenanceIntervalDays: (json['maintenanceIntervalDays'] as num?)?.toInt(),
  );

  final int id;
  final String name;
  final SpecType specType;

  /// Emekli cihazlar dahil. Sıfır değilse tür değiştirilemez (FR-56).
  final int assetCount;

  /// Boşsa periyodik bakım yoktur.
  final int? maintenanceIntervalDays;
}

/// Kategori ekleme ve güncelleme gövdesi. Backend üç alanı da ister; gönderilmeyen aralık silinir.
typedef CategoryInput = ({
  String name,
  SpecType specType,
  int? maintenanceIntervalDays,
});
