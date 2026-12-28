import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T04: administration.md ve search.md "Yetkilendirme", rota satırları (R13).
void main() {
  const staff = {UserRole.admin, UserRole.itStaff};
  const routes = {
    '/categories': (staff, null),
    '/categories/new': (staff, AppAction.categoryManage),
    '/categories/5/edit': (staff, AppAction.categoryManage),
    '/audit-logs': ({UserRole.admin}, null),
    // Menüde bölümü yoktur; yetkisi `actionForPath`'ten gelir (FR-71).
    '/search': (staff, AppAction.assetListAll),
    '/change-password': ({...UserRole.values}, null),
    '/departments': ({UserRole.admin}, null),
    '/departments/new': ({UserRole.admin}, AppAction.departmentManage),
    '/departments/5/edit': ({UserRole.admin}, AppAction.departmentManage),
  };
  routes.forEach((location, expected) {
    test('T04 $location (FR-55 - FR-60, FR-71, R13)', () {
      final (allowed, action) = expected;
      expect(actionForPath(location), action);
      for (final role in UserRole.values) {
        expect(
          redirectFor(
            status: AuthStatus.signedIn,
            mustChangePassword: false,
            location: location,
            role: role,
          ),
          allowed.contains(role) ? isNull : '/home',
          reason: '$role',
        );
      }
    });
  });
}
