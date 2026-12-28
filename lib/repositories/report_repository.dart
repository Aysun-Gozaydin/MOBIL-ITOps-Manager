import '../models/dashboard_summary.dart';
import '../models/reports.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Rapor uçları (`/api/v1/reports`): ana sayfa özetleri ve Raporlar ekranı.
class ReportRepository {
  ReportRepository(this._api);

  final ApiClient _api;

  /// Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10).
  Future<MySummary> fetchMySummary() async =>
      parseObject(await _api.get('/v1/reports/me'), MySummary.fromJson);

  /// Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11).
  Future<OrgSummary> fetchOrgSummary() async => parseObject(
    await _api.get('/v1/reports/overview'),
    OrgSummary.fromOverview,
  );

  /// Cihaz, talep ve bakım raporları; yalnızca ADMIN ve IT_STAFF (FR-46).
  Future<InventoryReport> fetchInventory() async => parseObject(
    await _api.get('/v1/reports/inventory'),
    InventoryReport.fromJson,
  );

  Future<TicketReport> fetchTickets() async =>
      parseObject(await _api.get('/v1/reports/tickets'), TicketReport.fromJson);

  Future<MaintenanceReport> fetchMaintenance() async => parseObject(
    await _api.get('/v1/reports/maintenance'),
    MaintenanceReport.fromJson,
  );

  /// Yalnızca ADMIN; IT_STAFF 403 alır (FR-47).
  Future<CostReport> fetchCosts() async =>
      parseObject(await _api.get('/v1/reports/costs'), CostReport.fromJson);
}
