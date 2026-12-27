import '../core/app_exception.dart';
import '../models/app_notification.dart';
import '../models/page_result.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Bildirim uçları (`/api/v1/notifications`). Her kullanıcı yalnızca kendi bildirimine ulaşır;
/// başkasınınki ADMIN'e de 404 döner (FR-41).
class NotificationRepository {
  NotificationRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  /// En yeni üstte.
  Future<PageResult<AppNotification>> fetchNotifications({
    int page = 0,
    bool unreadOnly = false,
  }) async => parseObject(
    await _api.get(
      '/v1/notifications',
      query: {'page': page, 'size': pageSize, if (unreadOnly) 'unread': true},
    ),
    (json) => PageResult.fromJson(json, AppNotification.fromJson),
  );

  /// Kullanıcının okunmamış bildirim sayısı (FR-42).
  Future<int> fetchUnreadCount() async =>
      _unread(await _api.get('/v1/notifications/unread-count'));

  /// Okundu yapar, kalan okunmamış sayısını döner (FR-43).
  Future<int> markRead(int id) async =>
      _unread(await _api.patch('/v1/notifications/$id/read'));

  /// Hepsini okundu yapar, kalan okunmamış sayısını döner (FR-43).
  Future<int> markAllRead() async =>
      _unread(await _api.post('/v1/notifications/read-all'));

  /// Kalıcı olarak siler; geri alma ucu yoktur (FR-44). Zaten yoksa istenen olmuştur.
  Future<void> delete(int id) async {
    try {
      await _api.delete('/v1/notifications/$id');
    } on AppException catch (e) {
      if (e.type != AppErrorType.notFound) rethrow;
    }
  }

  static int _unread(Object? data) {
    final unread = data is Map ? data['unread'] : null;
    if (unread is! num) throw const AppException.server();
    return unread.toInt();
  }
}
