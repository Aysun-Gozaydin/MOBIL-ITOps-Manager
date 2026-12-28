import '../core/app_exception.dart';
import '../core/formatters.dart';
import '../models/audit_entry.dart';
import '../models/page_result.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Denetim kaydı uçları (`/api/v1/audit-logs`), yalnızca ADMIN. Yazma ucu yoktur.
class AuditRepository {
  AuditRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  /// En yeni üstte. [from] ve [to] günleri dahildir; gün sunucunun gününe (UTC) göredir.
  Future<PageResult<AuditEntry>> fetchPage({
    int page = 0,
    AuditAction? action,
    String? entityType,
    DateTime? from,
    DateTime? to,
  }) async => parseObject(
    await _api.get(
      '/v1/audit-logs',
      query: {
        'page': page,
        'size': pageSize,
        'action': ?action?.apiValue,
        'entityType': ?entityType,
        if (from != null) 'from': formatApiDate(from),
        if (to != null) 'to': formatApiDate(to),
      },
    ),
    (json) => PageResult.fromJson(json, AuditEntry.fromJson),
  );

  /// Yalnızca kaydı olan türler.
  Future<List<String>> fetchEntityTypes() async {
    final data = await _api.get('/v1/audit-logs/entity-types');
    if (data is! List || data.any((type) => type is! String)) {
      throw const AppException.server();
    }
    return data.cast<String>();
  }
}
