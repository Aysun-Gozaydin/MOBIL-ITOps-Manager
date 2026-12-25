/// Kullanıcı rolleri (docs/06 "Roller"). Backend değerleri: ADMIN, IT_STAFF, EMPLOYEE.
enum UserRole {
  admin('ADMIN', 'Yönetici'),
  itStaff('IT_STAFF', 'BT Personeli'),
  employee('EMPLOYEE', 'Çalışan');

  const UserRole(this.apiValue, this.label);

  /// Backend'in JSON'da kullandığı değer.
  final String apiValue;

  /// Ekranda gösterilen Türkçe ad.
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

/// Backend değerini enum'a çevirir. Bilinmeyen değer hatadır, varsayılan uydurulmaz.
T enumFromApi<T extends ApiEnum>(List<T> values, Object? value) {
  for (final item in values) {
    if (item.apiValue == value) return item;
  }
  throw FormatException('Bilinmeyen $T: $value');
}

/// Cihaz durumu. "Zimmetli" ve "Bakımda" elle seçilmez, backend atar (FR-19).
enum AssetStatus implements ApiEnum {
  available('AVAILABLE', 'Müsait'),
  assigned('ASSIGNED', 'Zimmetli'),
  inMaintenance('IN_MAINTENANCE', 'Bakımda'),
  faulty('FAULTY', 'Arızalı'),
  retired('RETIRED', 'Emekli');

  const AssetStatus(this.apiValue, this.label);

  @override
  final String apiValue;
  final String label;
}

/// Cihazın fiziksel durumu.
enum PhysicalCondition implements ApiEnum {
  isNew('NEW', 'Yeni'),
  good('GOOD', 'İyi'),
  fair('FAIR', 'Orta'),
  poor('POOR', 'Kötü'),
  damaged('DAMAGED', 'Hasarlı');

  const PhysicalCondition(this.apiValue, this.label);

  @override
  final String apiValue;
  final String label;
}

/// Garanti durumu; backend bitiş tarihinden hesaplar.
enum WarrantyState implements ApiEnum {
  active('ACTIVE', 'Garantili'),
  expiringSoon('EXPIRING_SOON', 'Garantisi bitiyor'),
  expired('EXPIRED', 'Garantisi bitti'),
  noWarranty('NO_WARRANTY', 'Garanti bilgisi yok');

  const WarrantyState(this.apiValue, this.label);

  @override
  final String apiValue;
  final String label;
}

/// Kategorinin teknik özellik türü: formda ve detayda hangi alanların çıkacağını belirler.
/// Ekranda gösterilmez, bu yüzden Türkçe adı yoktur.
enum SpecType implements ApiEnum {
  computer('COMPUTER'),
  printer('PRINTER'),
  network('NETWORK'),
  monitor('MONITOR'),
  none('NONE');

  const SpecType(this.apiValue);

  @override
  final String apiValue;
}
