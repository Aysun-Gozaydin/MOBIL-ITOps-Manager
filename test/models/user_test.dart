import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/user.dart';

import '../fakes/sample_user.dart';

void main() {
  test('T01 tam cevap modele çevrilir (FR-06)', () {
    final user = User.fromJson(userJson(role: 'IT_STAFF'));
    expect(user.id, 12);
    expect(user.employeeId, 34);
    expect(user.fullName, 'Deneme Kişi');
    expect(user.role, UserRole.itStaff);
    expect(user.accountStatus, AccountStatus.active);
    expect(user.mustChangePassword, isFalse);
    expect(user.lastLoginAt!.toUtc().hour, 6);
    expect(user.createdAt, DateTime.utc(2026, 12, 1, 8)); // T14, FR-53
  });

  test('T01 boş olabilen alanlar null gelebilir (FR-06)', () {
    final user = User.fromJson(
      userJson()
        ..['phone'] = null
        ..['jobTitle'] = null
        ..['lastLoginAt'] = null,
    );
    expect(user.phone, isNull);
    expect(user.jobTitle, isNull);
    expect(user.lastLoginAt, isNull);
  });

  test('T01 bilinmeyen rol hata verir', () {
    expect(
      () => User.fromJson(userJson(role: 'SUPER_ADMIN')),
      throwsFormatException,
    );
  });

  test('withMustChangePassword yalnızca o alanı değiştirir (FR-04)', () {
    final user = sampleUser(mustChangePassword: true);
    final changed = user.withMustChangePassword(false);
    expect(changed.mustChangePassword, isFalse);
    expect(changed.email, user.email);
    expect(changed.role, user.role);
    expect(changed.phone, user.phone);
    expect(changed.lastLoginAt, user.lastLoginAt);
    expect(changed.createdAt, user.createdAt);
  });
}
