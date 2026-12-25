import '../core/app_exception.dart';
import '../services/api_client.dart';

/// Bildirim uçları (`/api/v1/notifications`). Liste, okundu yapma ve silme Adım 11'de eklenecek.
class NotificationRepository {
  NotificationRepository(this._api);

  final ApiClient _api;

  /// Kullanıcının okunmamış bildirim sayısı (FR-42).
  Future<int> fetchUnreadCount() async {
    final data = await _api.get('/v1/notifications/unread-count');
    final unread = data is Map ? data['unread'] : null;
    if (unread is! num) throw const AppException.server();
    return unread.toInt();
  }
}
