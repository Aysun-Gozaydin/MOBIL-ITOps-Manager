import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T06: docs/modules/assets.md "Yetkilendirme", rota satırları.
void main() {
  // Adres → açabilen roller (elle yazıldı).
  const allowed = {
    '/assets': {UserRole.admin, UserRole.itStaff, UserRole.employee},
    '/assets/scan': {UserRole.admin, UserRole.itStaff, UserRole.employee},
    '/assets/5': {UserRole.admin, UserRole.itStaff, UserRole.employee},
    '/assets/new': {UserRole.admin, UserRole.itStaff},
    '/assets/5/edit': {UserRole.admin, UserRole.itStaff},
  };

  test('T17 "scan" cihaz numarası sanılmaz (FR-62)', () {
    expect(actionForPath('/assets/scan'), AppAction.assetView);
    expect(actionForPath('/assets/scan/edit'), isNull);
  });

  allowed.forEach((location, roles) {
    test(
      '${location.endsWith('scan') ? 'T17' : 'T06'} $location yetkisi olmayanı ana sayfaya gönderir (R13)',
      () {
        for (final role in UserRole.values) {
          expect(
            redirectFor(
              status: AuthStatus.signedIn,
              mustChangePassword: false,
              location: location,
              role: role,
            ),
            roles.contains(role) ? null : '/home',
            reason: '$role',
          );
        }
      },
    );
  });
}
