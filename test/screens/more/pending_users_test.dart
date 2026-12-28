import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_user.dart';
import '../assets/asset_test_helpers.dart';

const _users = '/v1/users';

void main() {
  testWidgets('T09 yönetici bekleyen sayısını görür; onaydan sonra kalkar '
      '(FR-48, FR-49)', (tester) async {
    final pending = accountJson(status: 'PENDING', approved: false);
    final app = await openAt(
      tester,
      'ADMIN',
      '/more',
      responses: {
        _users: ok([pending, accountJson(id: 30)]),
        '/v1/users/21': ok(pending),
        '/v1/employees/51': ok(employeeJson(id: 51)),
        '/v1/users/21/status': ok(accountJson()),
      },
    );
    expect(find.text('1 onay bekliyor'), findsOneWidget);
    await tap(tester, find.text('Kullanıcılar'));
    await tap(tester, find.text('Elif Şahin').first);
    app.responses[_users] = ok([accountJson()]);
    await tap(tester, find.text('Onayla'));
    await tap(tester, find.widgetWithText(FilledButton, 'Onayla').last);
    await tap(tester, find.byTooltip('Geri'));
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Diğer'), findsOneWidget);
    expect(find.textContaining('onay bekliyor'), findsNothing);
  });

  testWidgets('T09 sekmeye dönünce sayı tazelenir (FR-48)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/more');
    expect(find.text('1 onay bekliyor'), findsOneWidget);
    await tap(tester, find.text('Ana sayfa'));
    app.responses[_users] = ok([
      for (var id = 40; id < 43; id++)
        accountJson(id: id, status: 'PENDING', approved: false),
    ]);
    await tap(tester, find.text('Diğer'));
    expect(find.text('3 onay bekliyor'), findsOneWidget);
  });

  testWidgets('T09 sayı alınamazsa yazı yok, sayfa bozulmaz (NFR-01)', (
    tester,
  ) async {
    await openAt(tester, 'ADMIN', '/more', responses: {_users: networkError});
    expect(find.text('Kullanıcılar'), findsOneWidget);
    expect(find.textContaining('onay bekliyor'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final role in ['IT_STAFF', 'EMPLOYEE']) {
    testWidgets('T09 $role için sayı istenmez (R14)', (tester) async {
      final app = await openAt(tester, role, '/more');
      expect(app.requestCount(_users), 0);
      expect(find.textContaining('onay bekliyor'), findsNothing);
    });
  }
}
