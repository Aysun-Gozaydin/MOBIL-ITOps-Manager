import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T05: docs/modules/maintenance.md "Yetkilendirme", rota satırları (R13).
void main() {
  // Hepsini ADMIN ve IT_STAFF açar, EMPLOYEE hiçbirini açamaz.
  const routes = {
    '/maintenance': AppAction.maintenanceView,
    '/maintenance/5': AppAction.maintenanceView,
    '/maintenance/new': AppAction.maintenanceCreate,
    '/maintenance/5/edit': AppAction.maintenanceUpdate,
  };

  routes.forEach((location, action) {
    test('T05 $location (FR-37 - FR-40, R13)', () {
      for (final role in UserRole.values) {
        final allowed = role != UserRole.employee;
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

  test('T05 adreslerin gerektirdiği işlem; "new" numara sanılmaz (R17)', () {
    routes.forEach((location, action) {
      if (location != '/maintenance') expect(actionForPath(location), action);
    });
    expect(actionForPath('/maintenance/yeni'), isNull);
  });
}
