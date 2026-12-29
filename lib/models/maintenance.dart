import '../core/formatters.dart';
import 'enums.dart';

// Bakım modelleri (docs/modules/maintenance.md "Veri modelleri", backend `MaintenanceDtos`).
// Zorunlu alan eksikse hata olur; varsayılan değer uydurulmaz.

int _int(Object? value) => (value as num).toInt();

int? _optionalInt(Object? value) => (value as num?)?.toInt();

/// Saatsiz tarih ("2026-12-23"); telefonun yerel günü olarak okunur, gün kaymaz.
DateTime? _optionalDate(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

/// Bir cihazın bakım kaydı: `GET /maintenance` (FR-37).
class MaintenanceItem {
  const MaintenanceItem({
    required this.id,
    required this.assetId,
    required this.assetTag,
    required this.assetModel,
    required this.type,
    required this.status,
    required this.scheduledDate,
    required this.coveredByWarranty,
    required this.isOverdue,
    this.startedDate,
    this.completedDate,
    this.assigneeId,
    this.assigneeName,
    this.cost,
    this.serviceProvider,
    this.description,
    this.partsReplaced,
    this.ticketId,
    this.faultId,
  });

  factory MaintenanceItem.fromJson(Map<String, dynamic> json) =>
      MaintenanceItem(
        id: _int(json['maintenanceId']),
        assetId: _int(json['assetId']),
        assetTag: json['assetTag'] as String,
        assetModel: json['assetModel'] as String,
        type: enumFromApi(MaintenanceType.values, json['maintenanceType']),
        status: enumFromApi(MaintenanceStatus.values, json['status']),
        scheduledDate: DateTime.parse(json['scheduledDate'] as String),
        startedDate: _optionalDate(json['startedDate']),
        completedDate: _optionalDate(json['completedDate']),
        assigneeId: _optionalInt(json['assignedToId']),
        assigneeName: json['assigneeName'] as String?,
        cost: json['cost'] as num?,
        coveredByWarranty: json['coveredByWarranty'] as bool,
        serviceProvider: json['serviceProvider'] as String?,
        description: json['description'] as String?,
        partsReplaced: json['partsReplaced'] as String?,
        ticketId: _optionalInt(json['ticketId']),
        faultId: _optionalInt(json['faultId']),
        isOverdue: json['overdue'] as bool,
      );

  /// Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar.
  /// Maliyet, firma, açıklama ve değişen parça yazılmaz.
  Map<String, dynamic> toCacheJson() => {
    'maintenanceId': id,
    'assetId': assetId,
    'assetTag': assetTag,
    'assetModel': assetModel,
    'maintenanceType': type.apiValue,
    'status': status.apiValue,
    'scheduledDate': formatApiDate(scheduledDate),
    'assigneeName': assigneeName,
    'coveredByWarranty': coveredByWarranty,
    'overdue': isOverdue,
  };

  final int id;
  final int assetId;
  final String assetTag;

  /// Marka ve model birlikte.
  final String assetModel;
  final MaintenanceType type;
  final MaintenanceStatus status;

  final DateTime scheduledDate;
  final DateTime? startedDate;
  final DateTime? completedDate;

  final int? assigneeId;
  final String? assigneeName;

  final num? cost;

  /// true ise tutar garantiye aittir, maliyet toplamına girmez (iş kuralı 8).
  final bool coveredByWarranty;
  final String? serviceProvider;
  final String? description;
  final String? partsReplaced;

  final int? ticketId;
  final int? faultId;

  /// Planlanan günü geçmiş ve başlatılmamış. Backend hesaplar, telefonda hesaplanmaz.
  final bool isOverdue;
}

/// Durum geçmişinin bir satırı.
class MaintenanceEvent {
  const MaintenanceEvent({
    required this.id,
    required this.newStatus,
    required this.changedByName,
    required this.changedAt,
    this.oldStatus,
  });

  factory MaintenanceEvent.fromJson(Map<String, dynamic> json) =>
      MaintenanceEvent(
        id: _int(json['historyId']),
        // Kaydın ilk satırında önceki durum yoktur.
        oldStatus: json['oldStatus'] == null
            ? null
            : enumFromApi(MaintenanceStatus.values, json['oldStatus']),
        newStatus: enumFromApi(MaintenanceStatus.values, json['newStatus']),
        changedByName: json['changedByName'] as String,
        changedAt: DateTime.parse(json['changedAt'] as String),
      );

  final int id;
  final MaintenanceStatus? oldStatus;
  final MaintenanceStatus newStatus;
  final String changedByName;
  final DateTime changedAt;
}

/// Kayıt ve durum geçmişi. Bütün işlemler de bunu döner.
class MaintenanceDetail {
  const MaintenanceDetail({required this.item, required this.history});

  factory MaintenanceDetail.fromJson(Map<String, dynamic> json) =>
      MaintenanceDetail(
        item: MaintenanceItem.fromJson(
          json['maintenance'] as Map<String, dynamic>,
        ),
        history: [
          for (final event in json['history'] as List<dynamic>)
            MaintenanceEvent.fromJson(event as Map<String, dynamic>),
        ],
      );

  final MaintenanceItem item;

  /// En eski üstte.
  final List<MaintenanceEvent> history;
}

String? _trimmed(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Bakım planlama isteği (FR-38).
class MaintenancePlanInput {
  const MaintenancePlanInput({
    required this.assetId,
    required this.type,
    required this.scheduledDate,
    this.assigneeId,
    this.ticketId,
    this.serviceProvider,
    this.description,
  });

  final int assetId;
  final MaintenanceType type;
  final DateTime scheduledDate;
  final int? assigneeId;
  final int? ticketId;
  final String? serviceProvider;
  final String? description;

  Map<String, dynamic> toJson() => {
    'assetId': assetId,
    'maintenanceType': type.apiValue,
    'scheduledDate': formatApiDate(scheduledDate),
    'assignedToId': assigneeId,
    'ticketId': ticketId,
    'serviceProvider': _trimmed(serviceProvider),
    'description': _trimmed(description),
  };
}

/// Bakım güncelleme isteği (FR-40). Backend gönderilmeyen alanı siler; bu yüzden bütün alanlar
/// zorunlu parametredir ve hepsi gider (iş kuralı 6).
class MaintenanceUpdateInput {
  const MaintenanceUpdateInput({
    required this.scheduledDate,
    required this.assigneeId,
    required this.cost,
    required this.coveredByWarranty,
    required this.serviceProvider,
    required this.description,
    required this.partsReplaced,
  });

  final DateTime scheduledDate;
  final int? assigneeId;
  final num? cost;
  final bool coveredByWarranty;
  final String? serviceProvider;
  final String? description;
  final String? partsReplaced;

  Map<String, dynamic> toJson() => {
    'scheduledDate': formatApiDate(scheduledDate),
    'assignedToId': assigneeId,
    'cost': cost,
    'coveredByWarranty': coveredByWarranty,
    'serviceProvider': _trimmed(serviceProvider),
    'description': _trimmed(description),
    'partsReplaced': _trimmed(partsReplaced),
  };
}
