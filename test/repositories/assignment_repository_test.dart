import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/assignment.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/repositories/assignment_repository.dart';
import 'package:itops_mobile/repositories/employee_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';

void main() {
  late FakeHttpAdapter adapter;
  late int notified;

  ApiClient api(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return ApiClient(
      config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
      tokenStorage: InMemoryTokenStorage('t'),
      httpClientAdapter: adapter,
    );
  }

  AssignmentRepository repo(Object? body, [int statusCode = 200]) {
    notified = 0;
    return AssignmentRepository(api(body, statusCode))
      ..changes.addListener(() => notified++);
  }

  void expectSent(String method, String path, [Object? data]) {
    final request = adapter.requests.single;
    expect((request.method, request.uri.path), (method, '/api/v1/$path'));
    expect(request.data, data);
  }

  test(
    'T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-22)',
    () async {
      final page = pageJson([assignmentJson()], total: 25, totalPages: 2);
      final result = await repo(page).fetchAssignments(query: '  ');
      expect((result.totalElements, result.hasNext), (25, true));
      expectSent('GET', 'assignments');
      expect(adapter.requests.single.uri.queryParameters, {
        'page': '0',
        'size': '20',
      });

      await repo(page).fetchAssignments(
        page: 1,
        query: ' dell ',
        active: true,
        employeeId: 34,
      );
      expect(adapter.requests.single.uri.queryParameters, {
        'page': '1',
        'size': '20',
        'q': 'dell',
        'active': 'true',
        'employeeId': '34',
      });

      // Geçmiş: "false" boş sayılmaz.
      await repo(page).fetchAssignments(active: false);
      expect(adapter.requests.single.uri.queryParameters['active'], 'false');
    },
  );

  test('T02 kendi zimmetleri, detay ve cihaz geçmişi (FR-23)', () async {
    final mine = await repo([assignmentJson()]).fetchMine();
    expect(mine.single.id, 7);
    expectSent('GET', 'assignments/my');

    expect((await repo(assignmentJson()).fetchAssignment(7)).id, 7);
    expectSent('GET', 'assignments/7');

    final history = await repo([
      assignmentJson(id: 8),
      assignmentJson(returnType: 'TRANSFER'),
    ]).fetchAssetHistory(1);
    expect(history.map((a) => a.id), [8, 7]);
    expectSent('GET', 'assets/1/assignments');
    expect(notified, 0);
  });

  test('T02 zimmetleme: durum her zaman gider, boş not null olur '
      '(FR-24)', () async {
    await repo(assignmentJson(), 201).assign(
      const AssignInput(
        assetId: 1,
        employeeId: 34,
        condition: PhysicalCondition.fair,
        notes: '  ',
      ),
    );
    expectSent('POST', 'assignments', {
      'assetId': 1,
      'employeeId': 34,
      'deliveryCondition': 'FAIR',
      'notes': null,
    });
    expect(notified, 1);

    const withNote = AssignInput(
      assetId: 1,
      employeeId: 34,
      condition: PhysicalCondition.isNew,
      notes: ' Çantalı ',
    );
    expect(withNote.toJson()['notes'], 'Çantalı');
  });

  test('T02 teslim onayı gövdesizdir (FR-25)', () async {
    final result = await repo(assignmentJson(acknowledged: true))
        .acknowledge(7);
    expect(result.state, AssignmentState.received);
    expectSent('POST', 'assignments/7/acknowledge');
    expect(notified, 1);
  });

  test('T02 iade: açıklama yalnızca "Hasarlı" ise gider (FR-26)', () async {
    await repo(assignmentJson(returnType: 'RETURN')).returnAsset(
      7,
      const ReturnInput(
        condition: PhysicalCondition.damaged,
        damageDescription: ' Ekran kırık ',
        markFaulty: true,
      ),
    );
    expectSent('POST', 'assignments/7/return', {
      'returnCondition': 'DAMAGED',
      'damageDescription': 'Ekran kırık',
      'markFaulty': true,
    });
    expect(notified, 1);

    // Önce "Hasarlı" seçilip açıklama yazılmış, sonra vazgeçilmiş.
    const input = ReturnInput(
      condition: PhysicalCondition.good,
      damageDescription: 'Ekran kırık',
    );
    expect(input.toJson(), {
      'returnCondition': 'GOOD',
      'damageDescription': null,
      'markFaulty': false,
    });
  });

  test('T02 devir tek istektir ve yeni zimmeti döner (FR-27)', () async {
    final result = await repo(assignmentJson(id: 8, employeeId: 40), 201)
        .transfer(
          7,
          const TransferInput(
            newEmployeeId: 40,
            condition: PhysicalCondition.poor,
            damageDescription: 'eski metin',
          ),
        );
    expect((result.id, result.employeeId), (8, 40));
    expectSent('POST', 'assignments/7/transfer', {
      'newEmployeeId': 40,
      'condition': 'POOR',
      'damageDescription': null,
    });
    expect(notified, 1);

    const damaged = TransferInput(
      newEmployeeId: 40,
      condition: PhysicalCondition.damaged,
      damageDescription: ' Çizik ',
    );
    expect(damaged.toJson()['damageDescription'], 'Çizik');
  });

  test('T02 reddedilen istek değişiklik bildirmez; okunamayan cevap bildirir '
      '(FR-24, NFR-04)', () async {
    const input = AssignInput(
      assetId: 1,
      employeeId: 34,
      condition: PhysicalCondition.good,
    );
    await expectLater(
      repo({
        'message': 'Bu cihazın zaten aktif bir zimmeti var',
      }, 409).assign(input),
      throwsA(
        isA<AppException>().having(
          (e) => e.type,
          'type',
          AppErrorType.conflict,
        ),
      ),
    );
    expect(notified, 0);

    await expectLater(
      repo({'assignmentId': 7}, 201).assign(input),
      throwsA(
        isA<AppException>().having((e) => e.type, 'type', AppErrorType.server),
      ),
    );
    expect(notified, 1);
  });

  test('T02 çalışan listesi yalnızca aktifleri ister (FR-24, FR-27)', () async {
    final employees = await EmployeeRepository(
      api([employeeJson(), employeeJson(id: 40, firstName: 'Işıl')]),
    ).fetchActive();
    expect(employees.map((e) => e.fullName), ['Deneme Kişi', 'Işıl Kişi']);
    expectSent('GET', 'employees');
    expect(adapter.requests.single.uri.queryParameters, {'active': 'true'});
  });
}
