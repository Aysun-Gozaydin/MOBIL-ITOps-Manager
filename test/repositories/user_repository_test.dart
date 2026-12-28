import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/repositories/user_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_user.dart';

void main() {
  late FakeHttpAdapter adapter;
  late int notified;

  UserRepository repo(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    notified = 0;
    return UserRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    )..changes.addListener(() => notified++);
  }

  void expectSent(String method, String path, [Object? data]) {
    final request = adapter.requests.single;
    expect((request.method, request.uri.path), (method, '/api/v1/$path'));
    expect(request.data, data);
  }

  test('T02 liste ve tek kullanıcı; haber vermez (FR-48)', () async {
    expect(await repo(accountsJson()).fetchAll(), hasLength(6));
    expectSent('GET', 'users');
    expect((await repo(accountJson()).fetchUser(21)).fullName, 'Elif Şahin');
    expectSent('GET', 'users/21');
    expect(notified, 0);
  });

  test('T02 hesap açma (FR-52)', () async {
    await repo(accountJson(), 201).create(
      employeeId: 51,
      role: UserRole.itStaff,
      temporaryPassword: ' Gecici-1 ',
    );
    // Parola olduğu gibi gider; kırpılsaydı kişi giriş yapamazdı.
    expectSent('POST', 'users', {
      'employeeId': 51,
      'role': 'IT_STAFF',
      'temporaryPassword': ' Gecici-1 ',
    });
    expect(notified, 1);
  });

  test('T02 durum ve rol (FR-49, FR-50, FR-51)', () async {
    await repo(accountJson()).changeStatus(21, AccountStatus.disabled);
    expectSent('PATCH', 'users/21/status', {'status': 'DISABLED'});
    expect(notified, 1);
    await repo(accountJson()).changeRole(21, UserRole.admin);
    expectSent('PATCH', 'users/21/role', {'role': 'ADMIN'});
    expect(notified, 1);
  });

  test('T02 reddedilen istek haber vermez (FR-51)', () async {
    await expectLater(
      repo({'message': 'x'}, 409).changeStatus(21, AccountStatus.disabled),
      throwsA(isA<AppException>()),
    );
    expect(notified, 0);
  });
}
