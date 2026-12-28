import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/asset_category.dart';
import 'package:itops_mobile/models/department.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/repositories/category_repository.dart';
import 'package:itops_mobile/repositories/department_repository.dart';
import 'package:itops_mobile/repositories/employee_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_catalog.dart';

void main() {
  late FakeHttpAdapter adapter;

  ApiClient api(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return ApiClient(
      config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
      tokenStorage: InMemoryTokenStorage('t'),
      httpClientAdapter: adapter,
    );
  }

  void expectSent(
    String method,
    String path, {
    Object? data,
    Map<String, String> query = const {},
  }) {
    final request = adapter.requests.single;
    expect((request.method, request.uri.path), (method, '/api/v1/$path'));
    expect(request.data, data);
    expect(request.uri.queryParameters, query);
  }

  test('T10 boş aralık ve boş açıklama (FR-55, FR-57)', () {
    final category = AssetCategory.fromJson(categoryJson(assetCount: 8));
    expect((category.maintenanceIntervalDays, category.assetCount), (null, 8));
    final full = AssetCategory.fromJson(categoryJson(interval: 90));
    expect(full.maintenanceIntervalDays, 90);
    final department = Department.fromJson(
      departmentJson(description: null, active: false),
    );
    expect((department.description, department.active), (null, false));
  });

  test('T11 kategori listesi (FR-15, FR-17, FR-55)', () async {
    final all = await CategoryRepository(api(categoriesJson())).fetchAll();
    expectSent('GET', 'asset-categories');
    expect(all.last.specType, SpecType.printer);
  });

  test('T11 kategori ekleme ve güncelleme; boş aralık null gider, listeler '
      'haber alır (FR-56)', () async {
    const input = (
      name: ' Tarayıcı ',
      specType: SpecType.none,
      maintenanceIntervalDays: null,
    );
    const body = {
      'name': 'Tarayıcı',
      'specType': 'NONE',
      'maintenanceIntervalDays': null,
    };
    var notified = 0;
    final repo = CategoryRepository(api(categoryJson(), 201))
      ..changes.addListener(() => notified++);
    await repo.create(input);
    expectSent('POST', 'asset-categories', data: body);
    expect(notified, 1);
    await CategoryRepository(api(categoryJson())).update(5, input);
    expectSent('PUT', 'asset-categories/5', data: body);
  });

  test('T11 departman listeleri (FR-17, FR-57)', () async {
    await DepartmentRepository(api(departmentsJson())).fetchAll();
    expectSent('GET', 'departments');
    await DepartmentRepository(api(departmentsJson())).fetchActive();
    expectSent('GET', 'departments', query: {'active': 'true'});
  });

  test('T11 departman ekleme, güncelleme, durum (FR-58, FR-59)', () async {
    final json = departmentJson();
    await DepartmentRepository(api(json, 201)).create(' Satış ', '  ');
    expectSent(
      'POST',
      'departments',
      data: {'name': 'Satış', 'description': null},
    );
    await DepartmentRepository(api(json)).update(3, 'Satış', 'Bayiler');
    expectSent(
      'PUT',
      'departments/3',
      data: {'name': 'Satış', 'description': 'Bayiler'},
    );
    var notified = 0;
    final repo = DepartmentRepository(api(json))
      ..changes.addListener(() => notified++);
    await repo.changeStatus(3, active: false);
    expectSent('PATCH', 'departments/3/status', data: {'active': false});
    expect(notified, 1);
  });

  test('T11 reddedilen istek haber vermez (FR-59)', () async {
    var notified = 0;
    final repo = DepartmentRepository(api({'message': 'x'}, 409))
      ..changes.addListener(() => notified++);
    await expectLater(
      repo.changeStatus(3, active: false),
      throwsA(isA<AppException>()),
    );
    expect(notified, 0);
  });

  test('T11 departman başına aktif çalışan (FR-57)', () async {
    final counts = await EmployeeRepository(
      api([
        employeeJson(id: 1),
        employeeJson(id: 2),
        {...employeeJson(id: 3), 'departmentId': 9},
      ]),
    ).countActiveByDepartment();
    expectSent('GET', 'employees', query: {'active': 'true'});
    expect(counts, {3: 2, 9: 1});
  });
}
