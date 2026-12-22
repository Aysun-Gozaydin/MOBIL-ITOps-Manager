import '../core/app_exception.dart';
import '../models/health_info.dart';
import '../services/api_client.dart';

/// Sunucunun ve veritabanının cevap verip vermediğini sorar (docs/03 "Sunucunun uyanması").
class HealthRepository {
  HealthRepository(this._api);

  /// Render ücretsiz planda uykudan uyanma 75,7 sn ölçüldü (2026-12-22); sınır 120 sn.
  static const wakeTimeout = Duration(seconds: 120);

  final ApiClient _api;

  /// `GET /api/health` (veritabanına gider). Tokensız çağrılır.
  Future<HealthInfo> fetchHealth({
    Duration receiveTimeout = wakeTimeout,
  }) async {
    final data = await _api.get('/health', receiveTimeout: receiveTimeout);
    if (data is! Map<String, dynamic>) throw const AppException.server();
    try {
      return HealthInfo.fromJson(data);
    } on Object {
      // Beklenmeyen biçim: teknik ayrıntı gösterilmez (NFR-04).
      throw const AppException.server();
    }
  }
}
