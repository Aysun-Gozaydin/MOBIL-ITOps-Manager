import '../core/app_exception.dart';
import '../models/dashboard_summary.dart';
import '../services/api_client.dart';

/// Rapor uçları (`/api/v1/reports`). Bu adımda yalnızca ana sayfa özetleri; grafikler Adım 12'de.
class ReportRepository {
  ReportRepository(this._api);

  final ApiClient _api;

  /// Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10).
  Future<MySummary> fetchMySummary() async =>
      _parse(await _api.get('/v1/reports/me'), MySummary.fromJson);

  /// Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11).
  Future<OrgSummary> fetchOrgSummary() async {
    final data = await _api.get('/v1/reports/overview');
    // Cevapta ayrıca listeler de var; sayılar yalnızca `summary` içindedir.
    return _parse(data is Map ? data['summary'] : null, OrgSummary.fromJson);
  }

  static T _parse<T>(Object? data, T Function(Map<String, dynamic>) fromJson) {
    if (data is! Map<String, dynamic>) throw const AppException.server();
    try {
      return fromJson(data);
    } on Object {
      // Beklenmeyen biçim: teknik ayrıntı gösterilmez (NFR-04).
      throw const AppException.server();
    }
  }
}
