import 'enums.dart';

// Zimmet modeli (docs/modules/assignments.md "Veri modelleri", backend `AssignmentItem`).
// Zorunlu alan eksikse hata olur; varsayılan değer uydurulmaz.

int _int(Object? value) => (value as num).toInt();

DateTime? _date(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

/// Zimmetin durumu. Backend'de böyle bir alan yoktur, tarihlerden çıkarılır.
enum AssignmentState {
  pending('Teslim bekliyor'),
  received('Teslim alındı'),
  returned('İade edildi'),
  transferred('Devredildi');

  const AssignmentState(this.label);

  final String label;

  /// Cihaz hâlâ bu kişide mi?
  bool get isActive => this == pending || this == received;
}

/// Bir cihazın bir çalışana verilmesi. Liste, detay ve bütün işlemler aynı nesneyi döner
/// (FR-22 - FR-27).
class Assignment {
  const Assignment({
    required this.id,
    required this.assetId,
    required this.assetTag,
    required this.categoryName,
    required this.brand,
    required this.model,
    required this.assetStatus,
    required this.employeeId,
    required this.employeeName,
    required this.departmentName,
    required this.assignedAt,
    required this.assignedByName,
    required this.deliveryCondition,
    required this.state,
    this.serialNumber,
    this.employeeTitle,
    this.notes,
    this.acknowledgedAt,
    this.returnedAt,
    this.returnedByName,
    this.returnCondition,
    this.damageDescription,
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final acknowledgedAt = _date(json['acknowledgedAt']);
    final returnedAt = _date(json['returnedAt']);
    return Assignment(
      id: _int(json['assignmentId']),
      assetId: _int(json['assetId']),
      assetTag: json['assetTag'] as String,
      categoryName: json['categoryName'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      assetStatus: enumFromApi(AssetStatus.values, json['assetStatus']),
      serialNumber: json['serialNumber'] as String?,
      employeeId: _int(json['employeeId']),
      employeeName: json['employeeName'] as String,
      departmentName: json['departmentName'] as String,
      employeeTitle: json['employeeTitle'] as String?,
      assignedAt: DateTime.parse(json['assignedAt'] as String),
      assignedByName: json['assignedByName'] as String,
      deliveryCondition: enumFromApi(
        PhysicalCondition.values,
        json['deliveryCondition'],
      ),
      notes: json['notes'] as String?,
      acknowledgedAt: acknowledgedAt,
      returnedAt: returnedAt,
      returnedByName: json['returnedByName'] as String?,
      returnCondition: json['returnCondition'] == null
          ? null
          : enumFromApi(PhysicalCondition.values, json['returnCondition']),
      damageDescription: json['damageDescription'] as String?,
      state: _stateOf(acknowledgedAt, returnedAt, json['returnType']),
    );
  }

  static AssignmentState _stateOf(
    DateTime? acknowledgedAt,
    DateTime? returnedAt,
    Object? returnType,
  ) {
    if (returnedAt == null) {
      return acknowledgedAt == null
          ? AssignmentState.pending
          : AssignmentState.received;
    }
    return switch (enumFromApi(ReturnType.values, returnType)) {
      ReturnType.returned => AssignmentState.returned,
      ReturnType.transferred => AssignmentState.transferred,
    };
  }

  /// Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar.
  /// Not ve hasar açıklaması yazılmaz.
  Map<String, dynamic> toCacheJson() => {
    'assignmentId': id,
    'assetId': assetId,
    'assetTag': assetTag,
    'categoryName': categoryName,
    'brand': brand,
    'model': model,
    'assetStatus': assetStatus.apiValue,
    'employeeId': employeeId,
    'employeeName': employeeName,
    'departmentName': departmentName,
    'assignedAt': assignedAt.toIso8601String(),
    'assignedByName': assignedByName,
    'deliveryCondition': deliveryCondition.apiValue,
    'acknowledgedAt': acknowledgedAt?.toIso8601String(),
    'returnedAt': returnedAt?.toIso8601String(),
    'returnType': switch (state) {
      AssignmentState.returned => ReturnType.returned.apiValue,
      AssignmentState.transferred => ReturnType.transferred.apiValue,
      _ => null,
    },
  };

  final int id;
  final int assetId;
  final String assetTag;
  final String categoryName;
  final String brand;
  final String model;

  /// Cihazın bugünkü durumu; zimmetin durumu değildir. Eski zimmette cihaz artık başkasında olabilir.
  final AssetStatus assetStatus;
  final String? serialNumber;

  final int employeeId;
  final String employeeName;
  final String departmentName;
  final String? employeeTitle;

  final DateTime assignedAt;
  final String assignedByName;
  final PhysicalCondition deliveryCondition;
  final String? notes;
  final DateTime? acknowledgedAt;

  final DateTime? returnedAt;
  final String? returnedByName;
  final PhysicalCondition? returnCondition;
  final String? damageDescription;

  final AssignmentState state;

  String get assetName => '$brand $model';
}

String? _trimmed(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Zimmetleme isteği (FR-24).
class AssignInput {
  const AssignInput({
    required this.assetId,
    required this.employeeId,
    required this.condition,
    this.notes,
  });

  final int assetId;
  final int employeeId;
  final PhysicalCondition condition;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'assetId': assetId,
    'employeeId': employeeId,
    'deliveryCondition': condition.apiValue,
    'notes': _trimmed(notes),
  };
}

/// Hasar açıklaması yalnızca "Hasarlı" seçiliyse gönderilir (iş kuralı 8).
String? _damage(PhysicalCondition condition, String? description) =>
    condition == PhysicalCondition.damaged ? _trimmed(description) : null;

/// İade isteği (FR-26).
class ReturnInput {
  const ReturnInput({
    required this.condition,
    this.damageDescription,
    this.markFaulty = false,
  });

  final PhysicalCondition condition;
  final String? damageDescription;

  /// İadeden sonra cihaz "Arızalı" yapılsın mı?
  final bool markFaulty;

  Map<String, dynamic> toJson() => {
    'returnCondition': condition.apiValue,
    'damageDescription': _damage(condition, damageDescription),
    'markFaulty': markFaulty,
  };
}

/// Devir isteği (FR-27).
class TransferInput {
  const TransferInput({
    required this.newEmployeeId,
    required this.condition,
    this.damageDescription,
  });

  final int newEmployeeId;
  final PhysicalCondition condition;
  final String? damageDescription;

  Map<String, dynamic> toJson() => {
    'newEmployeeId': newEmployeeId,
    'condition': condition.apiValue,
    'damageDescription': _damage(condition, damageDescription),
  };
}
