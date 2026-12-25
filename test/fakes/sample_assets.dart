/// Backend cevap biçiminde cihaz örnekleri (alan adları `AssetDtos`'tan).
Map<String, dynamic> assetListItemJson({
  int id = 1,
  String tag = 'A-0001',
  String status = 'ASSIGNED',
}) => {
  'assetId': id,
  'assetTag': tag,
  'categoryId': 1,
  'categoryName': 'Dizüstü Bilgisayar',
  'specType': 'COMPUTER',
  'brand': 'Dell',
  'model': 'Latitude 5440',
  'serialNumber': 'SN-DL-0001',
  'status': status,
  'physicalCondition': 'GOOD',
  'departmentId': null,
  'departmentName': null,
  'holderEmployeeId': 7,
  'holderName': 'Deneme Kişi',
  'location': 'A Blok / 2 / 201',
  'warrantyEndDate': '2027-11-20',
  'warrantyState': 'ACTIVE',
};

Map<String, dynamic> assetDetailJson() => {
  'assetId': 1,
  'assetTag': 'A-0001',
  'categoryId': 1,
  'categoryName': 'Dizüstü Bilgisayar',
  'specType': 'COMPUTER',
  'departmentId': null,
  'departmentName': null,
  'purchaseId': 42,
  'invoiceNumber': 'INV-2025-0101',
  'purchaseDate': '2025-11-20',
  'supplierId': 3,
  'supplierName': 'Deneme Tedarik',
  'brand': 'Dell',
  'model': 'Latitude 5440',
  'serialNumber': 'SN-DL-0001',
  'purchasePrice': 38500.50,
  'warrantyStartDate': '2025-11-20',
  'warrantyEndDate': '2027-11-20',
  'warrantyState': 'ACTIVE',
  'warrantyDaysLeft': 330,
  'physicalCondition': 'GOOD',
  'status': 'ASSIGNED',
  'notes': 'Çantasıyla verildi',
  'holderEmployeeId': 7,
  'holderName': 'Deneme Kişi',
  'activeAssignmentId': 15,
  'assignedAt': '2026-01-05T09:00:00Z',
  'acknowledgedAt': null,
  'currentLocation': {
    'locationId': 5,
    'building': 'A Blok',
    'floor': '2',
    'room': '201',
    'validFrom': '2026-01-05T09:00:00Z',
    'validTo': null,
    'changedById': 2,
    'changedByName': 'Deneme Yönetici',
    'note': null,
  },
  'totalMaintenanceCost': 1250,
  'specs': {'computerKind': 'LAPTOP', 'cpu': 'i5', 'ramGb': 16},
  'createdAt': '2025-11-20T08:00:00Z',
  'updatedAt': '2026-01-05T09:00:00Z',
};

/// Backend'in EMPLOYEE'ye gönderdiği hali (`AssetDetail.forEmployee`).
Map<String, dynamic> employeeAssetDetailJson() => {
  ...assetDetailJson(),
  for (final key in [
    'purchaseId',
    'invoiceNumber',
    'purchaseDate',
    'supplierId',
    'supplierName',
    'purchasePrice',
    'totalMaintenanceCost',
  ])
    key: null,
};

/// `GET /assets/{id}/timeline` olayı (`InsightQueryRepository.timeline`).
Map<String, dynamic> assetEventJson(
  String type, {
  String? subject,
  String? from,
  String? to,
  String? actor = 'Deneme Yönetici',
  String? note,
}) => {
  'eventTime': '2026-01-05T09:00:00Z',
  'seq': 0,
  'eventType': type,
  'actorName': actor,
  'subject': subject,
  'fromValue': from,
  'toValue': to,
  'note': note,
};

Map<String, dynamic> pageJson(
  List<Map<String, dynamic>> content, {
  int page = 0,
  int total = 1,
  int totalPages = 1,
}) => {
  'content': content,
  'page': page,
  'size': 20,
  'totalElements': total,
  'totalPages': totalPages,
};
