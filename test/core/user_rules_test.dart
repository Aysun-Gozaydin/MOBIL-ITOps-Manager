import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/core/user_rules.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/user.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

import '../fakes/sample_user.dart';

User _account(String status, {bool approved = true, int id = 21}) =>
    User.fromJson(accountJson(id: id, status: status, approved: approved));

void main() {
  test(
    'T01 dört ekran durumu; onaysız kapalı hesap reddedilmiştir (FR-48)',
    () {
      expect(
        AccountState.of(_account('PENDING', approved: false)),
        AccountState.pending,
      );
      expect(AccountState.of(_account('ACTIVE')), AccountState.active);
      expect(AccountState.of(_account('DISABLED')), AccountState.disabled);
      expect(
        AccountState.of(_account('DISABLED', approved: false)),
        AccountState.rejected,
      );
      expect(
        [for (final state in AccountState.values) state.label],
        ['Onay bekliyor', 'Aktif', 'Kapalı', 'Reddedildi'],
      );
    },
  );

  // Beklenenler docs/modules/user-role-management.md "İşlem çubuğu" tablosundan elle yazıldı.
  const byState = {
    ('PENDING', false): [UserOperation.approve, UserOperation.reject],
    ('ACTIVE', true): [UserOperation.changeRole, UserOperation.disable],
    ('DISABLED', true): [UserOperation.enable],
    ('DISABLED', false): [UserOperation.enable],
  };
  byState.forEach((key, expected) {
    final (status, approved) = key;
    test('T03 $status, onaylı: $approved → işlemler (FR-49 - FR-51)', () {
      final target = _account(status, approved: approved);
      for (final role in ['ADMIN', 'IT_STAFF', 'EMPLOYEE']) {
        expect(
          userOperations(
            actor: sampleUser(role: role),
            target: target,
            isEmployeeActive: true,
          ),
          role == 'ADMIN' ? expected : isEmpty,
          reason: role,
        );
      }
      // Pasif çalışanda yalnızca aktif hesap işlem görür: kapatılabilir.
      final whenInactive = userOperations(
        actor: sampleUser(role: 'ADMIN'),
        target: target,
        isEmployeeActive: false,
      );
      expect(whenInactive, status == 'ACTIVE' ? expected : isEmpty);
    });
  });

  test('T03 kendi hesabında hiçbir işlem yok, nedeni yazar (FR-50, FR-51)', () {
    final me = sampleUser(role: 'ADMIN');
    for (final target in [_account('ACTIVE', id: me.id), me]) {
      expect(
        userOperations(actor: me, target: target, isEmployeeActive: true),
        isEmpty,
      );
      expect(
        userLockReason(actor: me, target: target, isEmployeeActive: true),
        'Kendi rolünüzü ve hesabınızı değiştiremezsiniz',
      );
    }
  });

  test('T04 kullanıcı adresleri üç rolle (FR-48, FR-52, R13)', () {
    const allowed = {
      '/users': {UserRole.admin, UserRole.itStaff},
      '/users/21': {UserRole.admin, UserRole.itStaff},
      '/users/new': {UserRole.admin},
    };
    allowed.forEach((location, roles) {
      for (final role in UserRole.values) {
        expect(
          redirectFor(
            status: AuthStatus.signedIn,
            mustChangePassword: false,
            location: location,
            role: role,
          ),
          roles.contains(role) ? isNull : '/home',
          reason: '$role $location',
        );
      }
    });
    expect(actionForPath('/users/21'), AppAction.userView);
  });
}
