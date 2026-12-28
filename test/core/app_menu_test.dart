import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_menu.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// Beklenen menüler docs/05 ve docs/modules/dashboard.md'den elle yazıldı; koddan üretilmez.
const _staffTabs = [
  'Ana sayfa',
  'Cihazlar',
  'Talepler',
  'Bildirimler',
  'Diğer',
];
const _adminMore = [
  'Zimmetler',
  'Bakımlar',
  'Raporlar',
  'Kullanıcılar',
  'Kategoriler',
  'Departmanlar',
  'Denetim kaydı',
  'Profil',
  'Ayarlar',
  'Yardım',
  'Hakkında',
];
const _itStaffMore = [
  'Zimmetler',
  'Bakımlar',
  'Raporlar',
  'Kullanıcılar',
  'Kategoriler',
  'Profil',
  'Ayarlar',
  'Yardım',
  'Hakkında',
];
const _expected = {
  UserRole.admin: (_staffTabs, _adminMore),
  UserRole.itStaff: (_staffTabs, _itStaffMore),
  UserRole.employee: (
    ['Ana sayfa', 'Cihazlarım', 'Taleplerim', 'Bildirimler', 'Diğer'],
    ['Zimmetlerim', 'Profil', 'Ayarlar', 'Yardım', 'Hakkında'],
  ),
};

/// dashboard.md "Bölümler ve gereken yetki": rota → ADMIN, IT_STAFF, EMPLOYEE.
const _access = {
  '/home': (true, true, true),
  '/assets': (true, true, true),
  '/tickets': (true, true, true),
  '/notifications': (true, true, true),
  '/more': (true, true, true),
  '/assignments': (true, true, true),
  '/maintenance': (true, true, false),
  '/reports': (true, true, false),
  '/users': (true, true, false),
  '/categories': (true, true, false),
  '/departments': (true, false, false),
  '/audit-logs': (true, false, false),
  '/profile': (true, true, true),
  '/settings': (true, true, true),
  '/help': (true, true, true),
  '/about': (true, true, true),
};

void main() {
  _expected.forEach((role, menus) {
    test('T03 ${role.apiValue} menüsü doğru öğe, ad ve sırada (FR-09)', () {
      List<String> labels(List<AppSection> sections) => [
        for (final section in sections) section.label(role),
      ];
      expect(labels(bottomMenuFor(role)), menus.$1);
      expect(labels(moreMenuFor(role)), menus.$2);
    });
  });

  test('T04 her rol × her bölüm: yetkisiz olan ana sayfaya gider (R13)', () {
    expect(
      _access.keys,
      unorderedEquals([for (final s in AppSection.values) s.route]),
    );
    _access.forEach((route, allowed) {
      for (final (role, isAllowed) in [
        (UserRole.admin, allowed.$1),
        (UserRole.itStaff, allowed.$2),
        (UserRole.employee, allowed.$3),
      ]) {
        for (final location in [route, '$route/5']) {
          expect(
            redirectFor(
              status: AuthStatus.signedIn,
              mustChangePassword: false,
              location: location,
              role: role,
            ),
            isAllowed ? null : '/home',
            reason: '${role.apiValue} $location',
          );
        }
      }
    });
  });

  test('T04 benzer adres bölümün parçası sayılmaz (R13)', () {
    expect(sectionOf('/assets'), AppSection.assets);
    expect(sectionOf('/assets/5/edit'), AppSection.assets);
    expect(sectionOf('/assetsx'), isNull);
    expect(sectionOf('/login'), isNull);
    expect(sectionOf('/'), isNull);
  });
}
