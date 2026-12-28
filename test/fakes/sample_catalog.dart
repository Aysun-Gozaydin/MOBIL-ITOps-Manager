/// `GET /asset-categories` satırı.
Map<String, dynamic> categoryJson({
  int id = 1,
  String name = 'Yazıcı',
  String type = 'COMPUTER',
  int? interval,
  int assetCount = 0,
}) => {
  'categoryId': id,
  'name': name,
  'specType': type,
  'maintenanceIntervalDays': interval,
  'assetCount': assetCount,
};

/// Ada göre; 1 dolu, 5 boş.
List<Map<String, dynamic>> categoriesJson() => [
  categoryJson(
    id: 3,
    name: 'Ağ Cihazı',
    type: 'NETWORK',
    interval: 180,
    assetCount: 12,
  ),
  categoryJson(
    id: 2,
    name: 'Dizüstü Bilgisayar',
    interval: 365,
    assetCount: 60,
  ),
  categoryJson(id: 4, name: 'Monitör', type: 'MONITOR', assetCount: 25),
  categoryJson(id: 5, name: 'Telefon', type: 'NONE'),
  categoryJson(type: 'PRINTER', interval: 90, assetCount: 8),
];

/// `GET /departments` satırı.
Map<String, dynamic> departmentJson({
  int id = 3,
  String name = 'Muhasebe',
  String? description = 'Fatura ve ödemeler',
  bool active = true,
}) => {
  'departmentId': id,
  'name': name,
  'description': description,
  'active': active,
  'createdAt': '2026-12-01T08:00:00Z',
};

/// Ada göre; pasif olan ortada gelir.
List<Map<String, dynamic>> departmentsJson() => [
  departmentJson(id: 1, name: 'Arşiv', active: false, description: null),
  departmentJson(id: 2, name: 'Lojistik', description: null),
  departmentJson(),
];
