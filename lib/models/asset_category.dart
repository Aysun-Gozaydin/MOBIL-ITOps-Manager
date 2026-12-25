import 'enums.dart';

/// Cihaz kategorisi: `GET /asset-categories`. Bakım aralığı ve cihaz sayısı Adım 13'te eklenir.
class AssetCategory {
  const AssetCategory({
    required this.id,
    required this.name,
    required this.specType,
  });

  factory AssetCategory.fromJson(Map<String, dynamic> json) => AssetCategory(
    id: (json['categoryId'] as num).toInt(),
    name: json['name'] as String,
    specType: enumFromApi(SpecType.values, json['specType']),
  );

  final int id;
  final String name;
  final SpecType specType;
}
