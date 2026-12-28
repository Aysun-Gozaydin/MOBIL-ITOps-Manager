/// Kullanıcı rolleri (docs/06 "Roller"). Backend değerleri: ADMIN, IT_STAFF, EMPLOYEE.
enum UserRole implements LabeledEnum {
  admin('ADMIN', 'Yönetici'),
  itStaff('IT_STAFF', 'BT Personeli'),
  employee('EMPLOYEE', 'Çalışan');

  const UserRole(this.apiValue, this.label);

  @override
  final String apiValue;

  @override
  final String label;

  /// Backend değerini enum'a çevirir. Bilinmeyen değer bir hatadır: sessizce yanlış rol verilmez.
  static UserRole fromApi(String value) {
    for (final role in values) {
      if (role.apiValue == value) return role;
    }
    throw FormatException('Bilinmeyen rol: $value');
  }
}

/// Hesap durumu (docs/06 "Hesap durumları").
enum AccountStatus {
  pending('PENDING', 'Onay bekliyor'),
  active('ACTIVE', 'Aktif'),
  disabled('DISABLED', 'Kapalı');

  const AccountStatus(this.apiValue, this.label);

  /// Backend'in JSON'da kullandığı değer.
  final String apiValue;

  /// Ekranda gösterilen Türkçe ad.
  final String label;

  static AccountStatus fromApi(String value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }
    throw FormatException('Bilinmeyen hesap durumu: $value');
  }
}

/// Backend'de karşılığı olan enum. [enumFromApi] bütün yeni enum'lar için ortaktır.
abstract interface class ApiEnum {
  /// Backend'in JSON'da kullandığı değer.
  String get apiValue;
}

/// Ekranda Türkçe adıyla gösterilen enum.
abstract interface class LabeledEnum implements ApiEnum {
  String get label;
}

/// Backend değerini enum'a çevirir. Bilinmeyen değer hatadır, varsayılan uydurulmaz.
T enumFromApi<T extends ApiEnum>(List<T> values, Object? value) {
  for (final item in values) {
    if (item.apiValue == value) return item;
  }
  throw FormatException('Bilinmeyen $T: $value');
}

/// Cihaz durumu. "Zimmetli" ve "Bakımda" elle seçilmez, backend atar (FR-19).
enum AssetStatus implements LabeledEnum {
  available('AVAILABLE', 'Müsait'),
  assigned('ASSIGNED', 'Zimmetli'),
  inMaintenance('IN_MAINTENANCE', 'Bakımda'),
  faulty('FAULTY', 'Arızalı'),
  retired('RETIRED', 'Emekli');

  const AssetStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Kapanan zimmet nasıl kapandı? Ekrandaki adı `AssignmentState`'ten gelir.
enum ReturnType implements ApiEnum {
  returned('RETURN'),
  transferred('TRANSFER');

  const ReturnType(this.apiValue);

  @override
  final String apiValue;
}

/// Cihazın fiziksel durumu.
enum PhysicalCondition implements LabeledEnum {
  isNew('NEW', 'Yeni'),
  good('GOOD', 'İyi'),
  fair('FAIR', 'Orta'),
  poor('POOR', 'Kötü'),
  damaged('DAMAGED', 'Hasarlı');

  const PhysicalCondition(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Garanti durumu; backend bitiş tarihinden hesaplar.
enum WarrantyState implements LabeledEnum {
  active('ACTIVE', 'Garantili'),
  expiringSoon('EXPIRING_SOON', 'Garantisi bitiyor'),
  expired('EXPIRED', 'Garantisi bitti'),
  noWarranty('NO_WARRANTY', 'Garanti bilgisi yok');

  const WarrantyState(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Kategorinin teknik özellik türü: formda ve detayda hangi alanların çıkacağını belirler.
/// Ekranda gösterilmez, bu yüzden Türkçe adı yoktur.
enum SpecType implements LabeledEnum {
  computer('COMPUTER', 'Bilgisayar'),
  printer('PRINTER', 'Yazıcı'),
  network('NETWORK', 'Ağ cihazı'),
  monitor('MONITOR', 'Monitör'),
  none('NONE', 'Yok');

  const SpecType(this.apiValue, this.label);

  @override
  final String apiValue;

  @override
  final String label;
}

/// Arıza önemi ve talep önceliği; ikisinin değerleri aynıdır.
enum Severity implements LabeledEnum {
  low('LOW', 'Düşük'),
  medium('MEDIUM', 'Orta'),
  high('HIGH', 'Yüksek'),
  critical('CRITICAL', 'Kritik');

  const Severity(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Arıza kaydının durumu.
enum FaultStatus implements LabeledEnum {
  open('OPEN', 'Açık'),
  investigating('INVESTIGATING', 'İnceleniyor'),
  resolved('RESOLVED', 'Çözüldü'),
  unresolved('UNRESOLVED', 'Çözülemedi');

  const FaultStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Bakım türü.
enum MaintenanceType implements LabeledEnum {
  preventive('PREVENTIVE', 'Önleyici bakım'),
  corrective('CORRECTIVE', 'Düzeltici bakım');

  const MaintenanceType(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Bakım kaydının durumu.
enum MaintenanceStatus implements LabeledEnum {
  planned('PLANNED', 'Planlandı'),
  inProgress('IN_PROGRESS', 'Devam ediyor'),
  waiting('WAITING', 'Beklemede'),
  completed('COMPLETED', 'Tamamlandı'),
  cancelled('CANCELLED', 'İptal edildi');

  const MaintenanceStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Garanti servisinin sonucu.
enum WarrantyServiceStatus implements LabeledEnum {
  sent('SENT', 'Gönderildi'),
  completed('COMPLETED', 'Tamamlandı'),
  rejected('REJECTED', 'Reddedildi');

  const WarrantyServiceStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Destek talebinin durumu.
enum TicketStatus implements LabeledEnum {
  open('OPEN', 'Açık'),
  inProgress('IN_PROGRESS', 'İşlemde'),
  waiting('WAITING', 'Beklemede'),
  resolved('RESOLVED', 'Çözüldü'),
  closed('CLOSED', 'Kapalı');

  const TicketStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Destek talebinin önceliği. Çalışan seçemez, BT belirler (FR-30, FR-34).
enum TicketPriority implements LabeledEnum {
  low('LOW', 'Düşük'),
  medium('MEDIUM', 'Orta'),
  high('HIGH', 'Yüksek'),
  critical('CRITICAL', 'Kritik');

  const TicketPriority(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;

  /// Ana sayfadaki "Acil talep" sayısının kapsadığı öncelikler.
  bool get isUrgent => this == high || this == critical;
}

/// Destek talebinin kategorisi.
enum TicketCategory implements LabeledEnum {
  hardware('HARDWARE', 'Donanım'),
  software('SOFTWARE', 'Yazılım'),
  network('NETWORK', 'Ağ'),
  other('OTHER', 'Diğer');

  const TicketCategory(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Destek talebinin türü.
enum TicketType implements LabeledEnum {
  incident('INCIDENT', 'Arıza / sorun'),
  request('REQUEST', 'İstek');

  const TicketType(this.apiValue, this.label);

  @override
  final String apiValue;
  @override
  final String label;
}

/// Bildirimin türü (docs/modules/notifications.md "Türler").
enum NotificationType implements ApiEnum {
  ticketAssigned('TICKET_ASSIGNED'),
  ticketStatusChanged('TICKET_STATUS_CHANGED'),
  assetAssigned('ASSET_ASSIGNED'),
  maintenanceUpcoming('MAINTENANCE_UPCOMING'),
  maintenanceOverdue('MAINTENANCE_OVERDUE'),
  warrantyExpiring('WARRANTY_EXPIRING'),
  general('GENERAL');

  const NotificationType(this.apiValue);

  @override
  final String apiValue;

  /// Diğer enum'lardan farklı olarak bilinmeyen değer hata değildir: bildirim yardımcı bilgidir,
  /// yeni bir tür bütün listeyi açılmaz hale getirmesin.
  static NotificationType fromApi(String value) =>
      values.firstWhere((t) => t.apiValue == value, orElse: () => general);

  /// Günlük hatırlatma mı? İş sürüyorsa silinince yeniden oluşabilir.
  bool get isReminder => switch (this) {
    maintenanceUpcoming || maintenanceOverdue || warrantyExpiring => true,
    ticketAssigned || ticketStatusChanged || assetAssigned || general => false,
  };
}

/// Bildirimin önemi. Bilinmeyen değer sıradan sayılır.
enum NotificationSeverity implements ApiEnum {
  info('INFO'),
  warning('WARNING'),
  critical('CRITICAL');

  const NotificationSeverity(this.apiValue);

  @override
  final String apiValue;

  static NotificationSeverity fromApi(String value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => info);
}
