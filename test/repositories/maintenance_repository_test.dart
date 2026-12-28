import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/maintenance.dart';
import 'package:itops_mobile/models/maintenance_filters.dart';
import 'package:itops_mobile/repositories/maintenance_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_maintenance.dart';

void main() {
  late FakeHttpAdapter adapter;
  late int notified;

  MaintenanceRepository repo(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    notified = 0;
    return MaintenanceRepository(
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

  test('T02 liste: sayfa ve süzgeçler; haber vermez (FR-37)', () async {
    final page =
        await repo(pageJson([maintenanceJson()], total: 26, totalPages: 2))
            .fetchPage(
              page: 1,
              filters: const MaintenanceFilters(
                status: MaintenanceStatusFilter.open,
              ),
              now: DateTime.utc(2026, 12, 28),
            );
    expect((page.content.single.id, page.totalElements), (5, 26));
    expectSent('GET', 'maintenance');
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '1',
      'size': '20',
      'open': 'true',
      'sort': 'scheduledDate,asc',
    });
    expect(notified, 0);
  });

  test('T02 detay (FR-37)', () async {
    final detail = await repo(maintenanceDetailJson()).fetchDetail(5);
    expect(detail.history, hasLength(1));
    expectSent('GET', 'maintenance/5');
    expect(notified, 0);
  });

  test('T02 planlama gövdesi; boş metin null gider (FR-38)', () async {
    await repo(maintenanceDetailJson(), 201).plan(
      MaintenancePlanInput(
        assetId: 285,
        type: MaintenanceType.corrective,
        scheduledDate: DateTime(2026, 12, 30),
        assigneeId: 61,
        ticketId: 12,
        serviceProvider: '  ',
        description: ' Fan sesi ',
      ),
    );
    expectSent('POST', 'maintenance', {
      'assetId': 285,
      'maintenanceType': 'CORRECTIVE',
      'scheduledDate': '2026-12-30',
      'assignedToId': 61,
      'ticketId': 12,
      'serviceProvider': null,
      'description': 'Fan sesi',
    });
    expect(notified, 1);
  });

  test('T02 güncelleme yedi alanın hepsini gönderir (FR-40)', () async {
    await repo(maintenanceDetailJson()).update(
      5,
      MaintenanceUpdateInput(
        scheduledDate: DateTime(2026, 12, 30),
        assigneeId: null,
        cost: 100.5,
        coveredByWarranty: true,
        serviceProvider: 'Servis',
        description: 'Temizlik',
        partsReplaced: '',
      ),
    );
    expectSent('PUT', 'maintenance/5', {
      'scheduledDate': '2026-12-30',
      'assignedToId': null,
      'cost': 100.5,
      'coveredByWarranty': true,
      'serviceProvider': 'Servis',
      'description': 'Temizlik',
      'partsReplaced': null,
    });
    expect(notified, 1);
  });

  test('T02 durum değiştirme; reddedilirse haber verilmez (FR-39)', () async {
    await repo(maintenanceDetailJson())
        .changeStatus(5, MaintenanceStatus.inProgress);
    expectSent('PATCH', 'maintenance/5/status', {'status': 'IN_PROGRESS'});
    expect(notified, 1);

    const message = 'Bu cihazda zaten açık (devam eden/bekleyen) bir bakım var';
    await expectLater(
      repo({
        'message': message,
      }, 409).changeStatus(5, MaintenanceStatus.inProgress),
      throwsA(isA<AppException>().having((e) => e.message, 'message', message)),
    );
    expect(notified, 0);
  });
}
