import '../models/employee.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Çalışan uçları (`/api/v1/employees`). EMPLOYEE bu ucu çağıramaz (403).
class EmployeeRepository {
  EmployeeRepository(this._api);

  final ApiClient _api;

  /// Zimmet formundaki seçim listesi: yalnızca aktif çalışanlar, soyadı sırasıyla (FR-24, FR-27).
  Future<List<EmployeeOption>> fetchActive() async => parseList(
    await _api.get('/v1/employees', query: {'active': true}),
    EmployeeOption.fromJson,
  );
}
