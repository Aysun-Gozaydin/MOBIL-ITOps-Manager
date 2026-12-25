import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';

void main() {
  test('backend rol değerleri enum\'a çevrilir', () {
    expect(UserRole.fromApi('ADMIN'), UserRole.admin);
    expect(UserRole.fromApi('IT_STAFF'), UserRole.itStaff);
    expect(UserRole.fromApi('EMPLOYEE'), UserRole.employee);
  });

  test('her rolün Türkçe adı ve backend değeri var', () {
    for (final role in UserRole.values) {
      expect(UserRole.fromApi(role.apiValue), role);
      expect(role.label, isNotEmpty);
    }
  });

  test('bilinmeyen rol sessizce kabul edilmez', () {
    expect(() => UserRole.fromApi('SUPER_ADMIN'), throwsFormatException);
    expect(() => UserRole.fromApi('admin'), throwsFormatException);
  });

  test('hesap durumları çevrilir, bilinmeyen değer hata verir', () {
    for (final status in AccountStatus.values) {
      expect(AccountStatus.fromApi(status.apiValue), status);
      expect(status.label, isNotEmpty);
    }
    expect(() => AccountStatus.fromApi('REJECTED'), throwsFormatException);
  });
}
