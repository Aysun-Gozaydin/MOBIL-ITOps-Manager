import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../integration_test/support/write_guard.dart';
import '../../integration_test/support/write_rules.dart';
import '../fakes/fake_http_adapter.dart';

/// Uçtan uca testin izin listesi: kayıt adına değil, kayıt numarasına ve birebir gövdeye bakar (R15, R23).
void main() {
  const assetId = 275;
  const ticketId = 412;
  const maintenanceId = 87;
  late FakeHttpAdapter network;

  setUp(() => network = FakeHttpAdapter((_) async => jsonResponse({}, 200)));

  Map<String, dynamic> ticket({int asset = assetId, String? title}) => {
    'title': title ?? ScenarioTexts.title,
    'description': ScenarioTexts.description,
    'ticketType': 'INCIDENT',
    'category': 'HARDWARE',
    'assetId': asset,
  };
  Map<String, dynamic> maintenance({
    int asset = assetId,
    int forTicket = ticketId,
    String description = ScenarioTexts.maintenance,
  }) => {
    'assetId': asset,
    'ticketId': forTicket,
    'maintenanceType': 'CORRECTIVE',
    'description': description,
  };

  /// İstekleri aynı bekçiyle sırayla gönderir; her birinin ağa çıkıp çıkmadığını döner.
  Future<List<bool>> send(
    List<WriteRule> rules,
    List<(String, String, Map<String, dynamic>)> requests,
  ) async {
    final guard = WriteGuard(network, rules);
    final dio = Dio(BaseOptions(baseUrl: 'https://x/api'))
      ..httpClientAdapter = guard;
    final passed = <bool>[];
    for (final (method, path, body) in requests) {
      final before = network.requests.length;
      try {
        await dio.request<void>(
          path,
          data: body,
          options: Options(method: method),
        );
      } on DioException {
        // Bekçi durdurdu; aşağıda ağa çıkmadığı görülür.
      }
      passed.add(network.requests.length > before);
    }
    return passed;
  }

  Future<void> expectOnly(
    List<WriteRule> Function() rules, {
    required (String, String, Map<String, dynamic>) allowed,
    required List<(String, String, Map<String, dynamic>)> refused,
  }) async {
    expect(await send(rules(), [allowed]), [true], reason: '$allowed');
    for (final request in refused) {
      expect(await send(rules(), [request]), [false], reason: '$request');
    }
  }

  test(
    'R23: roles yalnızca plandaki cihaz numarasının durumunu değiştirir',
    () async {
      List<WriteRule> rules() => assetStatusRules(285);
      const path = '/v1/assets/285/status';
      await expectOnly(
        rules,
        allowed: ('PATCH', path, {'status': 'FAULTY'}),
        refused: [
          ('PATCH', '/v1/assets/284/status', {'status': 'FAULTY'}),
          ('PATCH', '/v1/assets/2850/status', {'status': 'FAULTY'}),
          ('PATCH', path, {'status': 'RETIRED'}),
          ('PUT', '/v1/assets/285', {'assetTag': 'LT-0136'}),
        ],
      );
      expect(
        await send(rules(), [
          ('PATCH', path, {'status': 'FAULTY'}),
          ('PATCH', path, {'status': 'AVAILABLE'}),
          ('PATCH', path, {'status': 'AVAILABLE'}),
        ]),
        [true, true, false],
      );
    },
  );

  test('R23: talep yalnızca plandaki cihaza ve birebir metinle açılır', () {
    return expectOnly(
      () => ticketCreateRules(assetId),
      allowed: ('POST', '/v1/tickets', ticket()),
      refused: [
        ('POST', '/v1/tickets', ticket(asset: 276)),
        (
          'POST',
          '/v1/tickets',
          ticket(title: '${ScenarioTexts.title} (başka)'),
        ),
        ('POST', '/v1/tickets', {...ticket(), 'description': 'Başka'}),
        ('POST', '/v1/tickets', {...ticket(), 'priority': 'CRITICAL'}),
      ],
    );
  });

  test('R23: ikinci talep gitmez', () async {
    expect(
      await send(ticketCreateRules(assetId), [
        ('POST', '/v1/tickets', ticket()),
        ('POST', '/v1/tickets', ticket()),
      ]),
      [true, false],
    );
  });

  test(
    'R23: talep oluşunca izin yalnızca onun numarasına ve notlarına verilir',
    () async {
      List<WriteRule> rules() => ticketFlowRules(ticketId, assetId);
      const status = '/v1/tickets/$ticketId/status';
      await expectOnly(
        rules,
        allowed: (
          'PATCH',
          status,
          {'status': 'RESOLVED', 'note': ScenarioTexts.resolution},
        ),
        refused: [
          ('PATCH', '/v1/tickets/311/status', {'status': 'IN_PROGRESS'}),
          ('PATCH', status, {'status': 'RESOLVED', 'note': 'Başka'}),
          ('PATCH', status, {'status': 'WAITING'}),
          ('PATCH', '/v1/tickets/311', {'priority': 'HIGH'}),
          (
            'PATCH',
            '/v1/tickets/$ticketId',
            {'priority': 'HIGH', 'category': 'OTHER'},
          ),
        ],
      );
      expect(
        await send(rules(), [
          ('PATCH', '/v1/tickets/$ticketId', {'priority': 'HIGH'}),
          ('PATCH', status, {'status': 'IN_PROGRESS'}),
          (
            'PATCH',
            status,
            {'status': 'RESOLVED', 'note': ScenarioTexts.resolution},
          ),
          (
            'PATCH',
            status,
            {'status': 'CLOSED', 'note': ScenarioTexts.closing},
          ),
          ('PATCH', status, {'status': 'IN_PROGRESS'}),
        ]),
        [true, true, true, true, false],
      );
    },
  );

  test('R23: bakım yalnızca bu talebe ve bu cihaza açılır', () {
    return expectOnly(
      () => ticketFlowRules(ticketId, assetId),
      allowed: ('POST', '/v1/maintenance', maintenance()),
      refused: [
        ('POST', '/v1/maintenance', maintenance(asset: 276)),
        ('POST', '/v1/maintenance', maintenance(forTicket: 311)),
        ('POST', '/v1/maintenance', maintenance(description: 'Başka')),
      ],
    );
  });

  test('R23: bakımın durumu yalnızca oluşan numarada, birer kez', () async {
    const path = '/v1/maintenance/$maintenanceId/status';
    await expectOnly(
      () => maintenanceStatusRules(maintenanceId),
      allowed: ('PATCH', path, {'status': 'IN_PROGRESS'}),
      refused: [
        ('PATCH', '/v1/maintenance/202/status', {'status': 'IN_PROGRESS'}),
        ('PATCH', path, {'status': 'CANCELLED'}),
      ],
    );
    expect(
      await send(maintenanceStatusRules(maintenanceId), [
        ('PATCH', path, {'status': 'IN_PROGRESS'}),
        ('PATCH', path, {'status': 'COMPLETED'}),
        ('PATCH', path, {'status': 'COMPLETED'}),
      ]),
      [true, true, false],
    );
  });
}
