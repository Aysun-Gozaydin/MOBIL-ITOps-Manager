import 'enums.dart';

/// Yaşam döngüsündeki olay türü (docs/modules/assets.md "Yaşam döngüsü olayları").
enum AssetEventType implements LabeledEnum {
  created('CREATED', 'Kaydedildi'),
  assigned('ASSIGNED', 'Zimmetlendi', 'Fiziksel durum'),
  returned('RETURNED', 'İade alındı', 'Fiziksel durum'),
  transferred('TRANSFERRED', 'Devredildi', 'Fiziksel durum'),
  location('LOCATION', 'Konum değişti'),
  fault('FAULT', 'Arıza bildirildi', 'Önem'),
  faultClosed('FAULT_CLOSED', 'Arıza kapandı'),
  maintenance('MAINTENANCE', 'Bakım durumu değişti'),
  warrantySent('WARRANTY_SENT', 'Garantiye gönderildi'),
  warrantyReturned('WARRANTY_RETURNED', 'Garantiden döndü', 'Sonuç'),
  ticket('TICKET', 'Talep açıldı');

  const AssetEventType(this.apiValue, this.label, [this.valueName = 'Durum']);

  @override
  final String apiValue;
  @override
  final String label;

  /// Olayın değerinin (`toValue`) ekrandaki adı.
  final String valueName;

  /// `fromValue` ve `toValue` bu olayda hangi enum'dur? Değer taşımayan olayda boştur.
  List<LabeledEnum> get _values => switch (this) {
    assigned || returned || transferred => PhysicalCondition.values,
    fault => Severity.values,
    faultClosed => FaultStatus.values,
    maintenance => MaintenanceStatus.values,
    warrantyReturned => WarrantyServiceStatus.values,
    ticket => TicketStatus.values,
    created || location || warrantySent => const [],
  };
}

/// Cihazın geçmişindeki bir olay (`GET /assets/{id}/timeline`, FR-21).
class AssetEvent {
  const AssetEvent({
    required this.time,
    required this.type,
    this.actorName,
    this.subject,
    this.change,
    this.note,
  });

  factory AssetEvent.fromJson(Map<String, dynamic> json) {
    final type = enumFromApi(AssetEventType.values, json['eventType']);
    final subject = _text(json['subject']);
    return AssetEvent(
      time: DateTime.parse(json['eventTime'] as String),
      type: type,
      actorName: _text(json['actorName']),
      // Bakımda konu, bakım türünün backend değeridir.
      subject: type == AssetEventType.maintenance
          ? enumFromApi(MaintenanceType.values, subject).label
          : subject,
      change: _change(type, _text(json['fromValue']), _text(json['toValue'])),
      note: _text(json['note']),
    );
  }

  final DateTime time;
  final AssetEventType type;
  final String? actorName;
  final String? subject;

  /// Türkçe değer: "Durum: Planlandı → Devam ediyor".
  final String? change;
  final String? note;

  static String? _change(AssetEventType type, String? from, String? to) {
    if (to == null) return null;
    String label(String value) => enumFromApi(type._values, value).label;
    return from == null
        ? '${type.valueName}: ${label(to)}'
        : '${type.valueName}: ${label(from)} → ${label(to)}';
  }

  static String? _text(Object? value) {
    final text = (value as String?)?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
