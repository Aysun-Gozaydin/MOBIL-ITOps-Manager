import '../models/dashboard_summary.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Rapor uçları (`/api/v1/reports`). Bu adımda yalnızca ana sayfa özetleri; grafikler Adım 12'de.
class ReportRepository {
  ReportRepository(this._api);

  final ApiClient _api;

  /// Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10).
  Future<MySummary> fetchMySummary() async =>
      parseObject(await _api.get('/v1/reports/me'), MySummary.fromJson);

  /// Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11).
  Future<OrgSummary> fetchOrgSummary() async {
    final data = await _api.get('/v1/reports/overview');
    // Cevapta ayrıca listeler de var; sayılar yalnızca `summary` içindedir.
    return parseObject(
      data is Map ? data['summary'] : null,
      OrgSummary.fromJson,
    );
  }
}
