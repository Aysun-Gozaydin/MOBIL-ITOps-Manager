import '../models/asset_specs.dart';
import '../models/audit_entry.dart';
import '../models/enums.dart';
import 'formatters.dart';

// Denetim kaydının Türkçe metinleri (docs/modules/administration.md "27. Denetim kaydı").
// Tabloda olmayan ad gizlenmez, ham haliyle görünür: kayıt eksik gösterilmemelidir.

const _entityLabels = {
  'users': 'Kullanıcı',
  'assets': 'Cihaz',
  'asset_location_history': 'Cihaz konumu',
  'computer_specs': 'Bilgisayar özellikleri',
  'printer_specs': 'Yazıcı özellikleri',
  'network_device_specs': 'Ağ cihazı özellikleri',
  'monitor_specs': 'Monitör özellikleri',
  'asset_categories': 'Kategori',
  'assignments': 'Zimmet',
  'support_tickets': 'Talep',
  'ticket_comments': 'Talep yorumu',
  'maintenance_records': 'Bakım',
  'fault_records': 'Arıza kaydı',
  'warranty_service_records': 'Garanti servisi',
  'suppliers': 'Tedarikçi',
  'purchases': 'Satın alma',
  'notifications': 'Bildirim',
};

String auditEntityLabel(String entityType) =>
    _entityLabels[entityType] ?? entityType;

String auditActionLabel(AuditEntry entry) =>
    entry.action?.label ?? entry.actionName;

/// "Kullanıcı #110"; numarası olmayan kayıtta yalnızca tür.
String auditRecordLabel(AuditEntry entry) {
  final label = auditEntityLabel(entry.entityType);
  return entry.entityId == null ? label : '$label #${entry.entityId}';
}

String auditActorLabel(AuditEntry entry) =>
    entry.actorName ??
    (entry.action == AuditAction.loginFailed
        ? 'Bilinmeyen kullanıcı'
        : 'Sistem');

/// Bir alanın değişimi. [before] veya [after] null ise alan o tarafta hiç yoktur.
typedef AuditChange = ({String label, String? before, String? after});

/// Kaydın alanları; iç içe değer (`specs`) kendi alanlarına açılır.
/// `unchanged`: iki tarafta da aynı olanlar.
({List<AuditChange> changed, List<AuditChange> unchanged}) auditChanges(
  AuditEntry entry,
) {
  final before = _flatten(entry.oldValues);
  final after = _flatten(entry.newValues);
  final changed = <AuditChange>[];
  final unchanged = <AuditChange>[];
  for (final key in {...before.keys, ...after.keys}) {
    String? text(Map<String, Object?> side) => side.containsKey(key)
        ? _valueText(entry.entityType, key, side[key])
        : null;
    final isSame =
        before.containsKey(key) &&
        after.containsKey(key) &&
        '${before[key]}' == '${after[key]}';
    (isSame ? unchanged : changed).add((
      label: _fieldLabels[key] ?? _specFields[key]?.label ?? key,
      before: text(before),
      after: text(after),
    ));
  }
  return (changed: changed, unchanged: unchanged);
}

Map<String, Object?> _flatten(Map<String, dynamic>? values) => {
  for (final MapEntry(:key, :value) in (values ?? const {}).entries)
    if (value is Map<String, dynamic> && value.isNotEmpty)
      ..._flatten(value)
    else
      key: value is Map && value.isEmpty ? null : value,
};

final Map<String, SpecField> _specFields = {
  for (final type in SpecType.values)
    for (final field in specFieldsOf(type)) field.key: field,
};

const _fieldLabels = {
  // Kullanıcı
  'role': 'Rol',
  'accountStatus': 'Hesap durumu',
  'email': 'E-posta',
  'reason': 'Neden',
  'employeeId': 'Çalışan',
  'employee': 'Çalışan',
  // Cihaz
  'assetTag': 'Etiket',
  'asset_tag': 'Etiket',
  'categoryId': 'Kategori',
  'departmentId': 'Departman',
  'purchaseId': 'Satın alma',
  'brand': 'Marka',
  'model': 'Model',
  'serialNumber': 'Seri no',
  'purchasePrice': 'Fiyat',
  'warrantyStartDate': 'Garanti başlangıcı',
  'warrantyEndDate': 'Garanti bitişi',
  'physicalCondition': 'Fiziksel durum',
  'status': 'Durum',
  'notes': 'Not',
  'specs': 'Teknik özellikler',
  'assetId': 'Cihaz',
  'locationId': 'Konum kaydı',
  'building': 'Bina',
  'floor': 'Kat',
  'room': 'Oda',
  // Kategori, tedarikçi, satın alma
  'name': 'Ad',
  'specType': 'Teknik özellik türü',
  'maintenanceIntervalDays': 'Bakım aralığı (gün)',
  'supplierId': 'Tedarikçi',
  'contactName': 'Yetkili',
  'phone': 'Telefon',
  'address': 'Adres',
  'active': 'Aktif',
  'invoiceNumber': 'Fatura no',
  'purchaseDate': 'Satın alma tarihi',
  // Zimmet
  'deliveryCondition': 'Teslim durumu',
  'returnCondition': 'İade durumu',
  'condition': 'Fiziksel durum',
  'damageDescription': 'Hasar açıklaması',
  'returnedAt': 'İade zamanı',
  'returnType': 'İşlem türü',
  'type': 'İşlem türü',
  'fromAssignmentId': 'Önceki zimmet',
  'fromEmployeeId': 'Devreden',
  'toEmployeeId': 'Devralan',
  'acknowledgedAt': 'Teslim onayı zamanı',
  'acknowledged': 'Teslim onayı',
  // Talep ve yorum
  'title': 'Başlık',
  'ticketType': 'Talep türü',
  'category': 'Kategori',
  'priority': 'Öncelik',
  'assignedToId': 'Sorumlu',
  'note': 'Not',
  'commentId': 'Yorum',
  'ticketId': 'Talep',
  'authorId': 'Yazan',
  'body': 'Yorum metni',
  // Bakım, arıza, garanti servisi
  'maintenanceType': 'Bakım türü',
  'scheduledDate': 'Planlanan tarih',
  'cost': 'Maliyet',
  'coveredByWarranty': 'Garanti kapsamında',
  'serviceProvider': 'Servis sağlayıcı',
  'description': 'Açıklama',
  'partsReplaced': 'Değişen parça',
  'faultType': 'Arıza türü',
  'severity': 'Önem',
  'cause': 'Sebep',
  'actionTaken': 'Yapılan işlem',
  'resolutionNote': 'Çözüm notu',
  'sentDate': 'Gönderim tarihi',
  'returnedDate': 'Dönüş tarihi',
  // Bildirim üretimi
  'trigger': 'Başlatan',
  'created': 'Oluşan bildirim',
};

/// Aynı "status" anahtarı her kayıt türünde başka bir enum'dur.
const _statusValues = <String, List<LabeledEnum>>{
  'assets': AssetStatus.values,
  'support_tickets': TicketStatus.values,
  'maintenance_records': MaintenanceStatus.values,
  'fault_records': FaultStatus.values,
  'warranty_service_records': WarrantyServiceStatus.values,
};

const _enumValues = <String, List<LabeledEnum>>{
  'role': UserRole.values,
  'physicalCondition': PhysicalCondition.values,
  'deliveryCondition': PhysicalCondition.values,
  'returnCondition': PhysicalCondition.values,
  'condition': PhysicalCondition.values,
  'specType': SpecType.values,
  'ticketType': TicketType.values,
  'category': TicketCategory.values,
  'priority': TicketPriority.values,
  'severity': Severity.values,
  'maintenanceType': MaintenanceType.values,
};

const _otherValues = {
  'reason': {
    'UNKNOWN_EMAIL': 'Kayıtlı olmayan e-posta',
    'BAD_PASSWORD': 'Yanlış parola',
    'LOCKED': 'Hesap geçici olarak kilitli',
    'ACCOUNT_PENDING': 'Hesap onay bekliyor',
    'ACCOUNT_DISABLED': 'Hesap kapalı',
  },
  'returnType': {'RETURN': 'İade', 'TRANSFER': 'Devir'},
  'type': {'RETURN': 'İade', 'TRANSFER': 'Devir'},
  'trigger': {'MANUAL': 'Elle', 'SCHEDULED': 'Zamanlanmış görev'},
};

const _moneyFields = {'purchasePrice', 'cost'};
final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String _valueText(String entityType, String key, Object? value) {
  // Backend iade ve teslim onayında boş değeri "null" metni olarak yazar.
  if (value == null || value == 'null' || value == '') return 'Boş';
  if (value is bool) return value ? 'Evet' : 'Hayır';
  // Kayıt numarası; adı günlükte yoktur.
  if (value is num && key.endsWith('Id')) return '#$value';
  final text = '$value';
  if (key == 'accountStatus') {
    for (final status in AccountStatus.values) {
      if (status.apiValue == text) return status.label;
    }
  }
  final options = key == 'status'
      ? _statusValues[entityType]
      : _enumValues[key];
  for (final option in options ?? const <LabeledEnum>[]) {
    if (option.apiValue == text) return option.label;
  }
  if (_otherValues[key]?[text] case final label?) return label;
  if (_moneyFields.contains(key)) {
    final amount = num.tryParse(text);
    if (amount != null) return formatMoney(amount);
  }
  if (_date.hasMatch(text)) return formatDate(DateTime.parse(text));
  return _specFields[key]?.display(value) ?? text;
}
