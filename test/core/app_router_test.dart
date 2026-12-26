import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T10: docs/modules/auth.md "Yetkilendirme" tablosunun her satırı, her adres için.
void main() {
  const all = ['/', '/login', '/register', '/change-password', '/home'];

  void expectTargets(
    AuthStatus status,
    Map<String, String?> targets, {
    bool mustChange = false,
  }) {
    expect(targets.keys, unorderedEquals(all));
    targets.forEach((location, target) {
      expect(
        redirectFor(
          status: status,
          mustChangePassword: mustChange,
          location: location,
          role: status == AuthStatus.signedIn ? UserRole.employee : null,
        ),
        target,
        reason: '$status $location',
      );
    });
  }

  test('T10 açılış kontrolü bitmeden hiçbir ekran açılmaz (R13)', () {
    expectTargets(AuthStatus.unknown, {
      '/': null,
      '/login': '/',
      '/register': '/',
      '/change-password': '/',
      '/home': '/',
    });
  });

  test('T10 oturum yoksa yalnızca giriş ve kayıt (R13)', () {
    expectTargets(AuthStatus.signedOut, {
      '/': '/login',
      '/login': null,
      '/register': null,
      '/change-password': '/login',
      '/home': '/login',
    });
  });

  test('T10 parola zorunluysa yalnızca parola ekranı (FR-04)', () {
    expectTargets(AuthStatus.signedIn, mustChange: true, {
      '/': '/change-password',
      '/login': '/change-password',
      '/register': '/change-password',
      '/change-password': null,
      '/home': '/change-password',
    });
  });

  test('T12 tanıtım yönlendirmesi (FR-68)', () {
    String? go(
      AuthStatus status,
      String location, {
      required bool seen,
      bool mustChange = false,
    }) => redirectFor(
      status: status,
      mustChangePassword: mustChange,
      location: location,
      role: status == AuthStatus.signedIn ? UserRole.employee : null,
      introSeen: seen,
    );

    for (final location in all) {
      expect(go(AuthStatus.signedOut, location, seen: false), '/intro');
    }
    expect(go(AuthStatus.signedOut, '/intro', seen: false), isNull);
    expect(go(AuthStatus.signedOut, '/intro', seen: true), '/login');
    expect(go(AuthStatus.unknown, '/intro', seen: false), '/');
    // Oturum varken tanıtım zorlanmaz, Yardım'dan açılabilir.
    expect(go(AuthStatus.signedIn, '/home', seen: false), isNull);
    expect(go(AuthStatus.signedIn, '/intro', seen: true), isNull);
    for (final location in ['/intro', '/help', '/about']) {
      expect(
        go(AuthStatus.signedIn, location, seen: true, mustChange: true),
        '/change-password',
      );
      if (location != '/intro') {
        expect(go(AuthStatus.signedOut, location, seen: true), '/login');
      }
    }
  });

  test('T10 oturum açıkken giriş ekranlarına dönülmez (FR-06)', () {
    expectTargets(AuthStatus.signedIn, {
      '/': '/home',
      '/login': '/home',
      '/register': '/home',
      '/change-password': null,
      '/home': null,
    });
  });
}
