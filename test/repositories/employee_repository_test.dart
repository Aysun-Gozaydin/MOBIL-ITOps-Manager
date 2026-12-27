import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/repositories/employee_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assignments.dart';

void main() {
  test('T14 tek çalışan: birim adı okunur (FR-53)', () async {
    final adapter = FakeHttpAdapter(
      (_) async => jsonResponse(employeeJson(), 200),
    );
    final person = await EmployeeRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    ).fetchById(34);
    expect(person.departmentName, 'Muhasebe');
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.uri.path, '/api/v1/employees/34');
  });
}
