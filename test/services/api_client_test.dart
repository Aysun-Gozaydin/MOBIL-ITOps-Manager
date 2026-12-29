import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';

const _config = AppConfig(
  apiBaseUrl: 'https://ornek.onrender.com/',
  isRelease: false,
);

void main() {
  late InMemoryTokenStorage storage;
  late FakeHttpAdapter adapter;
  late ApiClient client;
  late int expiredCalls;
  late int passwordCalls;

  void setUpClient(Future<ResponseBody> Function(RequestOptions) handler) {
    storage = InMemoryTokenStorage('gizli-token');
    adapter = FakeHttpAdapter(handler);
    expiredCalls = 0;
    passwordCalls = 0;
    client = ApiClient(
      config: _config,
      tokenStorage: storage,
      httpClientAdapter: adapter,
      onSessionExpired: () => expiredCalls++,
      onPasswordChangeRequired: () => passwordCalls++,
    );
  }

  Future<AppException> expectAppException(Future<dynamic> call) async {
    try {
      await call;
    } on AppException catch (e) {
      return e;
    }
    fail('AppException bekleniyordu');
  }

  test('adres /api ile birleşir, JSON cevap çözülmüş döner', () async {
    setUpClient((_) async => jsonResponse({'id': 7}, 200));
    final data = await client.get('/v1/assets/7');
    expect(data, {'id': 7});
    expect(
      adapter.requests.single.uri.toString(),
      'https://ornek.onrender.com/api/v1/assets/7',
    );
  });

  test('isConnected: cevap gelmezse false, hata cevabı dahil cevap gelince '
      'true (FR-63)', () async {
    var answers = false;
    setUpClient(
      (options) async => answers
          ? jsonResponse({'status': 500}, 500)
          : throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            ),
    );
    expect(client.isConnected.value, isTrue);
    await expectAppException(client.get('/v1/assets'));
    expect(client.isConnected.value, isFalse);
    answers = true;
    await expectAppException(client.get('/v1/assets'));
    expect(client.isConnected.value, isTrue);
  });

  test('korumalı isteğe Bearer token eklenir', () async {
    setUpClient((_) async => jsonResponse({}, 200));
    await client.get('/v1/assets');
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer gizli-token',
    );
  });

  test('giriş, kayıt ve sağlık isteklerine token eklenmez', () async {
    setUpClient((_) async => jsonResponse({}, 200));
    await client.post('/v1/auth/login', data: {'email': 'a', 'password': 'b'});
    await client.post('/v1/auth/register', data: {});
    await client.get('/health');
    await client.get('/health/live');
    for (final request in adapter.requests) {
      expect(
        request.headers.containsKey('Authorization'),
        isFalse,
        reason: request.path,
      );
    }
  });

  test('token yoksa Authorization başlığı hiç eklenmez', () async {
    setUpClient((_) async => jsonResponse({}, 200));
    storage.token = null;
    await client.get('/v1/assets');
    expect(
      adapter.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
  });

  test(
    'giriş dışı 401: token silinir, onSessionExpired çağrılır (FR-07)',
    () async {
      setUpClient(
        (_) async => jsonResponse({'status': 401, 'message': 'x'}, 401),
      );
      final e = await expectAppException(client.get('/v1/assets'));
      expect(e.type, AppErrorType.sessionExpired);
      expect(storage.token, isNull);
      expect(expiredCalls, 1);
    },
  );

  test('giriş isteğinde 401: token silinmez, oturum kapatılmaz', () async {
    const msg = 'E-posta veya parola hatalı ya da hesap kullanıma açık değil';
    setUpClient(
      (_) async => jsonResponse({'status': 401, 'message': msg}, 401),
    );
    final e = await expectAppException(client.post('/v1/auth/login', data: {}));
    expect(e.type, AppErrorType.unauthorized);
    expect(e.message, msg);
    expect(storage.token, 'gizli-token');
    expect(expiredCalls, 0);
  });

  test('403 token\'ı silmez, forbidden döner', () async {
    setUpClient(
      (_) async => jsonResponse({'status': 403, 'message': 'x'}, 403),
    );
    final e = await expectAppException(client.get('/v1/users'));
    expect(e.type, AppErrorType.forbidden);
    expect(storage.token, 'gizli-token');
    expect(expiredCalls, 0);
  });

  test('bağlantı hatası ve zaman aşımı network olur, token silinmez', () async {
    for (final error in <DioException Function(RequestOptions)>[
      (o) => DioException.connectionError(requestOptions: o, reason: 'yok'),
      (o) => DioException.connectionTimeout(
        requestOptions: o,
        timeout: ApiClient.connectTimeout,
      ),
      (o) => DioException.receiveTimeout(
        requestOptions: o,
        timeout: ApiClient.receiveTimeout,
      ),
    ]) {
      setUpClient((o) async => throw error(o));
      final e = await expectAppException(client.get('/v1/assets'));
      expect(e.type, AppErrorType.network);
      expect(storage.token, 'gizli-token');
    }
  });

  test('5xx server olur', () async {
    setUpClient((_) async => jsonResponse({'status': 500}, 500));
    final e = await expectAppException(client.get('/v1/assets'));
    expect(e.type, AppErrorType.server);
  });

  test(
    'varsayılan süreler 10/20 sn; istek başına cevap süresi verilebilir',
    () async {
      setUpClient((_) async => jsonResponse({}, 200));
      await client.get('/v1/assets');
      await client.get('/health', receiveTimeout: const Duration(seconds: 120));
      expect(adapter.requests[0].connectTimeout, const Duration(seconds: 10));
      expect(adapter.requests[0].receiveTimeout, const Duration(seconds: 20));
      expect(adapter.requests[1].receiveTimeout, const Duration(seconds: 120));
    },
  );

  test('çıkış isteğinde 401 oturum sonu sayılmaz (FR-08)', () async {
    setUpClient((_) async => jsonResponse({'status': 401}, 401));
    await expectAppException(client.post('/v1/auth/logout'));
    expect(storage.token, 'gizli-token');
    expect(expiredCalls, 0);
  });

  test(
    'T08 eski token ile geç gelen 401 yeni oturumu kapatmaz (FR-07)',
    () async {
      setUpClient((_) async {
        storage.token = 'yeni-token'; // istek yoldayken yeniden giriş yapıldı
        return jsonResponse({'status': 401}, 401);
      });
      await expectAppException(client.get('/v1/assets'));
      expect(storage.token, 'yeni-token');
      expect(expiredCalls, 0);
    },
  );

  test('aynı anda gelen iki 401 oturumu bir kez kapatır (FR-07)', () async {
    setUpClient((_) async => jsonResponse({'status': 401}, 401));
    await Future.wait([
      expectAppException(client.get('/v1/assets')),
      expectAppException(client.get('/v1/tickets')),
    ]);
    expect(storage.token, isNull);
    expect(expiredCalls, 1);
  });

  test(
    'parola değişimi zorunlu 403: bildirilir, token silinmez (FR-04)',
    () async {
      setUpClient(
        (_) async => jsonResponse({
          'status': 403,
          'message': 'Devam etmeden önce parolanızı değiştirmelisiniz',
        }, 403),
      );
      final e = await expectAppException(client.get('/v1/assets'));
      expect(e.type, AppErrorType.mustChangePassword);
      expect(passwordCalls, 1);
      expect(storage.token, 'gizli-token');
    },
  );
}
