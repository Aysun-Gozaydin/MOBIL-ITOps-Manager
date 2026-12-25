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
