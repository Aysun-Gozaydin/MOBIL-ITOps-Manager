import '../core/formatters.dart';
import 'enums.dart';

// Cihaz modelleri (docs/modules/assets.md "Veri modelleri", backend `AssetDtos`).
// Zorunlu alan eksikse hata olur; varsayılan değer uydurulmaz.

int? _optionalInt(Object? value) => (value as num?)?.toInt();

DateTime? _optionalDate(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

/// Liste satırı: `GET /assets` ve `GET /assets/my` (FR-13, FR-14).
class AssetListItem {
  const AssetListItem({
    required this.id,
    required this.assetTag,
    required this.categoryId,
    required this.categoryName,
    required this.specType,
    required this.brand,
    required this.model,
    required this.status,
    required this.physicalCondition,
    required this.warrantyState,
    this.serialNumber,
    this.departmentId,
    this.departmentName,
    this.holderEmployeeId,
    this.holderName,
    this.location,
    this.warrantyEndDate,
  });

  factory AssetListItem.fromJson(Map<String, dynamic> json) => AssetListItem(
    id: (json['assetId'] as num).toInt(),
    assetTag: json['assetTag'] as String,
    categoryId: (json['categoryId'] as num).toInt(),
    categoryName: json['categoryName'] as String,
    specType: enumFromApi(SpecType.values, json['specType']),
    brand: json['brand'] as String,
    model: json['model'] as String,
    serialNumber: json['serialNumber'] as String?,
    status: enumFromApi(AssetStatus.values, json['status']),
    physicalCondition: enumFromApi(
      PhysicalCondition.values,
      json['physicalCondition'],
    ),
    departmentId: _optionalInt(json['departmentId']),
    departmentName: json['departmentName'] as String?,
    holderEmployeeId: _optionalInt(json['holderEmployeeId']),
    holderName: json['holderName'] as String?,
    location: json['location'] as String?,
    warrantyEndDate: _optionalDate(json['warrantyEndDate']),
    warrantyState: enumFromApi(WarrantyState.values, json['warrantyState']),
  );

  /// Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar.
  Map<String, dynamic> toCacheJson() => {
    'assetId': id,
    'assetTag': assetTag,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'specType': specType.apiValue,
    'brand': brand,
    'model': model,
    'status': status.apiValue,
    'physicalCondition': physicalCondition.apiValue,
    'departmentName': departmentName,
    'holderName': holderName,
    'warrantyState': warrantyState.apiValue,
  };

  final int id;

  /// Demirbaş etiketi; kurumda tekildir.
  final String assetTag;
  final int categoryId;
  final String categoryName;
  final SpecType specType;
  final String brand;
  final String model;
  final String? serialNumber;
  final AssetStatus status;
  final PhysicalCondition physicalCondition;

  /// Cihazı ortak kullanan departman; kişiye zimmetli cihazda boştur.
  final int? departmentId;
  final String? departmentName;
  final int? holderEmployeeId;
  final String? holderName;

  /// Hazır metin: "A Blok / 2 / 201".
  final String? location;
  final DateTime? warrantyEndDate;
  final WarrantyState warrantyState;

  String get title => '$brand $model';
}

/// Cihazın bulunduğu yer. [validTo] boşsa güncel konumdur.
class AssetLocation {
  const AssetLocation({
    required this.id,
    required this.building,
    required this.validFrom,
    required this.changedById,
    required this.changedByName,
    this.floor,
    this.room,
    this.validTo,
    this.note,
  });

  factory AssetLocation.fromJson(Map<String, dynamic> json) => AssetLocation(
    id: (json['locationId'] as num).toInt(),
    building: json['building'] as String,
    floor: json['floor'] as String?,
    room: json['room'] as String?,
    validFrom: DateTime.parse(json['validFrom'] as String),
    validTo: _optionalDate(json['validTo']),
    changedById: (json['changedById'] as num).toInt(),
    changedByName: json['changedByName'] as String,
    note: json['note'] as String?,
  );

  final int id;
  final String building;
  final String? floor;
  final String? room;
  final DateTime validFrom;
  final DateTime? validTo;
  final int changedById;
  final String changedByName;
  final String? note;
}

/// Cihaz detayı: `GET /assets/{id}` (FR-16).
/// Backend `EMPLOYEE`'ye satın alma alanlarını ve [totalMaintenanceCost]'u boş gönderir.
class AssetDetail {
  const AssetDetail({
    required this.id,
    required this.assetTag,
    required this.categoryId,
    required this.categoryName,
    required this.specType,
    required this.brand,
    required this.model,
    required this.status,
    required this.physicalCondition,
    required this.warrantyState,
    required this.specs,
    required this.createdAt,
    required this.updatedAt,
    this.serialNumber,
    this.departmentId,
    this.departmentName,
    this.purchaseId,
    this.invoiceNumber,
    this.purchaseDate,
    this.supplierId,
    this.supplierName,
    this.purchasePrice,
    this.warrantyStartDate,
    this.warrantyEndDate,
    this.warrantyDaysLeft,
    this.notes,
    this.holderEmployeeId,
    this.holderName,
    this.activeAssignmentId,
    this.assignedAt,
    this.acknowledgedAt,
    this.currentLocation,
    this.totalMaintenanceCost,
  });

  factory AssetDetail.fromJson(Map<String, dynamic> json) {
    final location = json['currentLocation'] as Map<String, dynamic>?;
    return AssetDetail(
      id: (json['assetId'] as num).toInt(),
      assetTag: json['assetTag'] as String,
      categoryId: (json['categoryId'] as num).toInt(),
      categoryName: json['categoryName'] as String,
      specType: enumFromApi(SpecType.values, json['specType']),
      brand: json['brand'] as String,
      model: json['model'] as String,
      serialNumber: json['serialNumber'] as String?,
      status: enumFromApi(AssetStatus.values, json['status']),
      physicalCondition: enumFromApi(
        PhysicalCondition.values,
        json['physicalCondition'],
      ),
      departmentId: _optionalInt(json['departmentId']),
      departmentName: json['departmentName'] as String?,
      purchaseId: _optionalInt(json['purchaseId']),
      invoiceNumber: json['invoiceNumber'] as String?,
      purchaseDate: _optionalDate(json['purchaseDate']),
      supplierId: _optionalInt(json['supplierId']),
      supplierName: json['supplierName'] as String?,
      purchasePrice: json['purchasePrice'] as num?,
      warrantyStartDate: _optionalDate(json['warrantyStartDate']),
      warrantyEndDate: _optionalDate(json['warrantyEndDate']),
      warrantyState: enumFromApi(WarrantyState.values, json['warrantyState']),
      warrantyDaysLeft: _optionalInt(json['warrantyDaysLeft']),
      notes: json['notes'] as String?,
      holderEmployeeId: _optionalInt(json['holderEmployeeId']),
      holderName: json['holderName'] as String?,
      activeAssignmentId: _optionalInt(json['activeAssignmentId']),
      assignedAt: _optionalDate(json['assignedAt']),
      acknowledgedAt: _optionalDate(json['acknowledgedAt']),
      currentLocation: location == null
          ? null
          : AssetLocation.fromJson(location),
      totalMaintenanceCost: json['totalMaintenanceCost'] as num?,
      specs: _readSpecs(json['specs'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// Backend ekran boyutunu istekte sayı ister, cevapta metin ("27") gönderir; ikisi de okunur.
  static Map<String, Object?> _readSpecs(Map<String, dynamic> json) {
    final size = json['screenSizeInch'];
    return {...json, if (size is String) 'screenSizeInch': num.parse(size)};
  }

  final int id;
  final String assetTag;
  final int categoryId;
  final String categoryName;
  final SpecType specType;
  final String brand;
  final String model;
  final String? serialNumber;
  final AssetStatus status;
  final PhysicalCondition physicalCondition;
  final int? departmentId;
  final String? departmentName;

  final int? purchaseId;
  final String? invoiceNumber;
  final DateTime? purchaseDate;
  final int? supplierId;
  final String? supplierName;
  final num? purchasePrice;

  final DateTime? warrantyStartDate;
  final DateTime? warrantyEndDate;
  final WarrantyState warrantyState;

  /// Garanti bitmişse eksidir.
  final int? warrantyDaysLeft;

  final String? notes;

  final int? holderEmployeeId;
  final String? holderName;

  /// Doluysa cihazın sahibi vardır. Bakımdaki cihazın da sahibi olabilir; [status]'a bakmak yetmez.
  final int? activeAssignmentId;
  final DateTime? assignedAt;
  final DateTime? acknowledgedAt;

  final AssetLocation? currentLocation;
  final num? totalMaintenanceCost;

  /// Kategoriye göre teknik özellikler; girilmemişse boştur.
  final Map<String, Object?> specs;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get title => '$brand $model';
}

/// Ekleme ve düzenleme isteğinin gövdesi (FR-17, FR-18).
class AssetInput {
  const AssetInput({
    required this.assetTag,
    required this.brand,
    required this.model,
    required this.physicalCondition,
    this.departmentId,
    this.purchaseId,
    this.serialNumber,
    this.purchasePrice,
    this.warrantyStartDate,
    this.warrantyEndDate,
    this.notes,
    this.specs = const {},
  });

  /// Var olan cihazın bütün düzenlenebilir alanları. Güncelleme bütün alanların yerine geçtiği için
  /// formda görünmeyen [purchaseId] de taşınır; yoksa fatura bağı silinirdi (iş kuralı 6).
  factory AssetInput.fromDetail(AssetDetail asset) => AssetInput(
    assetTag: asset.assetTag,
    brand: asset.brand,
    model: asset.model,
    physicalCondition: asset.physicalCondition,
    departmentId: asset.departmentId,
    purchaseId: asset.purchaseId,
    serialNumber: asset.serialNumber,
    purchasePrice: asset.purchasePrice,
    warrantyStartDate: asset.warrantyStartDate,
    warrantyEndDate: asset.warrantyEndDate,
    notes: asset.notes,
    specs: asset.specs,
  );

  final String assetTag;
  final String brand;
  final String model;
  final PhysicalCondition physicalCondition;
  final int? departmentId;
  final int? purchaseId;
  final String? serialNumber;
  final num? purchasePrice;
  final DateTime? warrantyStartDate;
  final DateTime? warrantyEndDate;
  final String? notes;
  final Map<String, Object?> specs;

  /// Kategori yalnızca eklemede gönderilir; sonradan değişmez.
  Map<String, Object?> toCreateJson(int categoryId) => {
    'categoryId': categoryId,
    ...toUpdateJson(),
  };

  /// Boş alanlar da `null` olarak yazılır: kullanıcı alanı temizlediyse backend de temizler.
  Map<String, Object?> toUpdateJson() => {
    'assetTag': assetTag.trim(),
    'departmentId': departmentId,
    'purchaseId': purchaseId,
    'brand': brand.trim(),
    'model': model.trim(),
    'serialNumber': _blankToNull(serialNumber),
    'purchasePrice': purchasePrice,
    'warrantyStartDate': _apiDate(warrantyStartDate),
    'warrantyEndDate': _apiDate(warrantyEndDate),
    'physicalCondition': physicalCondition.apiValue,
    'notes': _blankToNull(notes),
    'specs': _cleanSpecs(),
  };

  /// Hiç değer girilmemişse `null` (iş kuralı 7). Yazıcıda işaretlenmemiş kutu (`false`) tek başına
  /// değer sayılmaz: backend onu değer sayar ve yazıcı türünü ister.
  Map<String, Object?>? _cleanSpecs() {
    final cleaned = <String, Object?>{};
    for (final MapEntry(:key, :value) in specs.entries) {
      final clean = value is String ? _blankToNull(value) : value;
      if (clean != null) cleaned[key] = clean;
    }
    return cleaned.values.every((value) => value == false) ? null : cleaned;
  }

  static String? _apiDate(DateTime? date) =>
      date == null ? null : formatApiDate(date);

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
