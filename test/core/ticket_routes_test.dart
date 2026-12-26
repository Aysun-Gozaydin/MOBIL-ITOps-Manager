import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_router.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';

/// T05: docs/modules/tickets.md "Yetkilendirme", rota satırları (R13). Üç rol de açabilir;
/// başkasının talebini backend 403 ile reddeder.
void main() {
  test(
    'T05 talep adresleri: oturum varsa açılır, yoksa girişe gider (R13)',
    () {
      for (final location in ['/tickets', '/tickets/new', '/tickets/5']) {
        for (final role in UserRole.values) {
          expect(
            redirectFor(
              status: AuthStatus.signedIn,
              mustChangePassword: false,
              location: location,
              role: role,
            ),
            isNull,
            reason: '$role $location',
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
      }
    },
  );

  test('T05 "new" talep numarası sanılmaz (FR-30)', () {
    expect(actionForPath('/tickets/new'), AppAction.ticketCreate);
    expect(actionForPath('/tickets/yeni'), isNull);
  });
}
