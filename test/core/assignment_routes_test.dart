import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T05: docs/modules/assignments.md "Yetkilendirme", rota satırları (R13).
void main() {
  // (adres, EMPLOYEE açabilir mi); ADMIN ve IT_STAFF hepsini açar.
  const routes = {
    '/assignments': true,
    '/assignments/5': true,
    '/assignments/new': false,
    '/assignments/5/return': false,
    '/assignments/5/transfer': false,
  };

  routes.forEach((location, employeeCan) {
    test('T05 $location (FR-22 - FR-27, R13)', () {
      for (final role in UserRole.values) {
        final allowed = role != UserRole.employee || employeeCan;
        expect(
          redirectFor(
            status: AuthStatus.signedIn,
            mustChangePassword: false,
            location: location,
            role: role,
          ),
          allowed ? isNull : '/home',
          reason: '$role',
        );
      }
      expect(
        redirectFor(
          status: AuthStatus.signedOut,
          mustChangePassword: false,
          location: location,
        ),
        '/login',
      );
    });
  });

  test('T05 "new" zimmet numarası sanılmaz (FR-24)', () {
    expect(actionForPath('/assignments/new'), AppAction.assignmentCreate);
    expect(actionForPath('/assignments/yeni'), isNull);
  });
}
