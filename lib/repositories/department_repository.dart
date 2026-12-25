import '../models/department.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Departman uçları (`/api/v1/departments`). Yönetim işlemleri Adım 13'te eklenecek.
class DepartmentRepository {
  DepartmentRepository(this._api);

  final ApiClient _api;

  /// Cihaz formundaki seçim listesi: yalnızca aktif departmanlar (FR-17, FR-18).
  Future<List<Department>> fetchActive() async => parseList(
    await _api.get('/v1/departments', query: {'active': true}),
    Department.fromJson,
  );
}
