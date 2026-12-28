import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../integration_test/support/write_guard.dart';
import '../fakes/fake_http_adapter.dart';

/// Uçtan uca testin buluta beklenmeyen kayıt yazmasını önleyen bekçi (R15, R23).
void main() {
  late FakeHttpAdapter network;
  late WriteGuard guard;
  late Dio dio;
  var status = 200;

  setUp(() {
    status = 200;
    network = FakeHttpAdapter((_) async => jsonResponse({}, status));
    guard = WriteGuard(network, [
      WriteRule(
        'POST',
        '/v1/tickets',
        max: 1,
        allows: (body) => body['title'] == 'MOB-TEST',
      ),
    ]);
    dio = Dio(BaseOptions(baseUrl: 'https://x/api'))..httpClientAdapter = guard;
  });

  Future<void> expectBlocked(Future<void> request, String reason) async {
    await expectLater(request, throwsA(isA<DioException>()));
    expect(guard.violation, contains(reason));
  }

  test('R23: okuma serbest, izinli yazma sınırı kadar gider', () async {
    await dio.get<void>('/v1/tickets');
    await dio.post<void>('/v1/tickets', data: {'title': 'MOB-TEST'});
    expect(guard.violation, isNull);
    expect(network.requests, hasLength(2));
  });

  test('R23: ikinci kayıt ağa çıkmadan durur', () async {
    await dio.post<void>('/v1/tickets', data: {'title': 'MOB-TEST'});
    await expectBlocked(
      dio.post<void>('/v1/tickets', data: {'title': 'MOB-TEST'}),
      'sınırı doldu',
    );
    expect(network.requests, hasLength(1));
  });

  test('R23: cevabı gelmeyen yazma da sayılır, ikincisi gitmez', () async {
    status = 500;
    await expectLater(
      dio.post<void>('/v1/tickets', data: {'title': 'MOB-TEST'}),
      throwsA(isA<DioException>()),
    );
    await expectBlocked(
      dio.post<void>('/v1/tickets', data: {'title': 'MOB-TEST'}),
      'sınırı doldu',
    );
    expect(network.requests, hasLength(1));
  });

  test(
    'R23: başka gövde, başka yol ve ihlalden sonraki her istek durur',
    () async {
      await expectBlocked(
        dio.post<void>('/v1/tickets', data: {'title': 'Başka'}),
        'İzin verilmeyen',
      );
      await expectBlocked(
        dio.delete<void>('/v1/tickets/1/comments/1'),
        'İzin verilmeyen',
      );
      await expectBlocked(dio.get<void>('/v1/tickets'), 'İzin verilmeyen');
      expect(network.requests, isEmpty);
    },
  );

  test('R15: red denemesi yalnızca boş gövdeyle ve bir kez gider', () async {
    status = 403;
    guard.expectForbidden('POST', '/v1/users');
    await expectLater(
      dio.post<void>('/v1/users', data: <String, dynamic>{}),
      throwsA(isA<DioException>()),
    );
    expect(guard.violation, isNull);
    await expectBlocked(
      dio.post<void>('/v1/users', data: <String, dynamic>{}),
      'İzin verilmeyen',
    );
    expect(network.requests, hasLength(1));
  });

  test('R15: 403 dışındaki cevap ve dolu gövde ihlaldir', () async {
    guard.expectForbidden('POST', '/v1/users');
    await expectBlocked(
      dio.post<void>('/v1/users', data: <String, dynamic>{}),
      '403 bekleniyordu, 200 geldi',
    );

    final other = WriteGuard(network)..expectForbidden('POST', '/v1/users');
    dio.httpClientAdapter = other;
    await expectLater(
      dio.post<void>('/v1/users', data: {'role': 'ADMIN'}),
      throwsA(isA<DioException>()),
    );
    expect(other.violation, contains('boş değil'));
    expect(network.requests, hasLength(1));
  });
}
