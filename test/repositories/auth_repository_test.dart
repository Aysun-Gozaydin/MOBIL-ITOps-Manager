import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/repositories/auth_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_user.dart';

void main() {
  late FakeHttpAdapter adapter;

  AuthRepository repository(Object? body, int statusCode) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return AuthRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    );
  }

  void expectRequest(String method, String path, Object? data) {
    final RequestOptions request = adapter.requests.single;
    expect(request.method, method);
    expect(request.uri.path, '/api/v1/auth/$path');
    expect(request.data, data);
  }

  final serverError = isA<AppException>().having(
    (e) => e.type,
    'type',
    AppErrorType.server,
  );

  test(
    'T02 giriş: e-posta kırpılır, parolaya dokunulmaz, 120 sn (FR-01)',
    () async {
      final token = await repository({
        'accessToken': 'abc',
        'tokenType': 'Bearer',
        'expiresInSeconds': 28800,
        'role': 'ADMIN',
        'mustChangePassword': false,
      }, 200).login(email: ' a@b.c ', password: ' p ');
      expect(token, 'abc');
      expectRequest('POST', 'login', {'email': 'a@b.c', 'password': ' p '});
      expect(
        adapter.requests.single.receiveTimeout,
        const Duration(seconds: 120),
      );
    },
  );

  test('T02 kayıt: backend cümlesi döner, 120 sn (FR-02, FR-03)', () async {
    final message = await repository({
      'message': 'Bilgi',
    }, 202).register(email: 'a@b.c ', password: '12345678');
    expect(message, 'Bilgi');
    expectRequest('POST', 'register', {
      'email': 'a@b.c',
      'password': '12345678',
    });
    expect(
      adapter.requests.single.receiveTimeout,
      const Duration(seconds: 120),
    );
  });

  test('T02 me: kullanıcı modele çevrilir, 20 sn (FR-06)', () async {
    final user = await repository(userJson(), 200).fetchMe();
    expect(user.email, 'deneme@ornek.local');
    expectRequest('GET', 'me', null);
    expect(adapter.requests.single.receiveTimeout, ApiClient.receiveTimeout);
  });

  test('T14 telefon: alan her istekte vardır, boşluk atılır, güncel kullanıcı '
      'döner (FR-53)', () async {
    for (final (typed, sent) in [
      (' 0555 000 00 00 ', '0555 000 00 00'),
      ('', ''),
      ('   ', ''),
    ]) {
      final user = await repository(
        userJson()..['phone'] = sent.isEmpty ? null : sent,
        200,
      ).updatePhone(typed);
      expectRequest('PUT', 'me', {'phone': sent});
      expect(user.phone, sent.isEmpty ? isNull : sent);
    }
  });

  test('T02 parola değiştirme, yeni token döner (FR-05)', () async {
    final token = await repository({
      'accessToken': 'yeni-token',
      'mustChangePassword': false,
    }, 200).changePassword(currentPassword: 'eski', newPassword: 'yeni');
    expect(token, 'yeni-token');
    expectRequest('POST', 'change-password', {
      'currentPassword': 'eski',
      'newPassword': 'yeni',
    });
  });

  test('T02 çıkış (FR-08)', () async {
    await repository(null, 204).logout();
    expectRequest('POST', 'logout', null);
  });

  test('beklenmeyen cevap biçimi server hatası olur (NFR-04)', () async {
    await expectLater(
      repository({'x': 1}, 200).login(email: 'a', password: 'b'),
      throwsA(serverError),
    );
    await expectLater(
      repository({'x': 1}, 202).register(email: 'a', password: 'b'),
      throwsA(serverError),
    );
    await expectLater(
      repository({'userId': 1}, 200).fetchMe(),
      throwsA(serverError),
    );
  });
}
