import '../models/employee.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Çalışan uçları (`/api/v1/employees`). EMPLOYEE yalnızca kendi kaydını okuyabilir.
class EmployeeRepository {
  EmployeeRepository(this._api);

  final ApiClient _api;

  /// Zimmet formundaki seçim listesi: yalnızca aktif çalışanlar, soyadı sırasıyla (FR-24, FR-27).
  Future<List<EmployeeOption>> fetchActive() async => parseList(
    await _api.get('/v1/employees', query: {'active': true}),
    EmployeeOption.fromJson,
  );

  /// Departman numarası → aktif çalışan sayısı. Departman cevabında sayı yoktur (FR-57, FR-59).
  Future<Map<int, int>> countActiveByDepartment() async {
    final counts = <int, int>{};
    for (final employee in await fetchActive()) {
      counts.update(employee.departmentId, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Tek çalışan; Profil'de birim adı için (FR-53).
  Future<EmployeeOption> fetchById(int id) async =>
      parseObject(await _api.get('/v1/employees/$id'), EmployeeOption.fromJson);
}
