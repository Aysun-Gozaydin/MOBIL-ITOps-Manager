import '../core/app_exception.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';
import 'notification_badge_provider.dart';
import 'paged_list_provider.dart';

/// Bildirim listesinin durumu (FR-41, FR-43). Kendi işlemlerimiz listeyi baştan yüklemez.
class NotificationListProvider extends PagedListProvider<AppNotification> {
  NotificationListProvider({
    required NotificationRepository repository,
    required this._badge,
  }) : _repo = repository,
       super(changes: _badge.reloads);

  final NotificationRepository _repo;
  final NotificationBadgeProvider _badge;

  bool _unreadOnly = false;

  /// Bu ekranda okundu yapılanlar: isteği daha önce atılmış bir liste cevabı onları geri çevirmesin.
  final Set<int> _read = {};

  /// Sunucudaki listede kaç kayıt geçildi? Sonraki sayfa buradan bulunur (iş kuralı 7).
  int _passed = 0;

  /// Sunucudaki listeden çıkardığımız kayıt sayısı.
  int _removed = 0;

  bool get unreadOnly => _unreadOnly;

  @override
  bool get isFiltered => _unreadOnly;

  @override
  int idOf(AppNotification item) => item.id;

  void setUnreadOnly(bool value) {
    if (value == _unreadOnly) return;
    _unreadOnly = value;
    load();
  }

  @override
  Future<ListSlice<AppNotification>> fetchSlice(Object? cursor) async {
    final page = cursor == null
        ? 0
        : _passed ~/ NotificationRepository.pageSize;
    final removedBefore = _removed;
    final result = await _repo.fetchNotifications(
      page: page,
      unreadOnly: _unreadOnly,
    );
    // İstek sürerken çıkarılanlar da düşülür: fazlası yalnızca tekrar getirir, eksiği kayıt atlatır.
    _passed =
        (page + 1) * NotificationRepository.pageSize -
        (_removed - removedBefore);
    return (
      items: [
        for (final item in result.content)
          _read.contains(item.id) ? item.asRead() : item,
      ],
      total: result.totalElements,
      next: result.hasNext ? page + 1 : null,
    );
  }

  /// Okundu yapar (FR-43). Hata döner, satır o zaman okunmamış kalır.
  Future<AppException?> markRead(AppNotification item) async {
    if (item.isRead || !_read.add(item.id)) return null;
    if (_unreadOnly) _leftServerList();
    try {
      await _badge.follow(() => _repo.markRead(item.id));
    } on AppException catch (e) {
      if (e.type == AppErrorType.notFound) {
        _remove(item);
        return null;
      }
      _read.remove(item.id);
      return e;
    }
    // Filtre açıkken satır yerinde, okunmuş görünümde kalır; sonraki yenilemede çıkar.
    replaceItems([
      for (final other in items) other.id == item.id ? other.asRead() : other,
    ], totalChange: _unreadOnly ? -1 : 0);
    return null;
  }

  /// Hepsini okundu yapar (FR-43).
  Future<AppException?> markAllRead() async {
    try {
      await _badge.follow(_repo.markAllRead);
    } on AppException catch (e) {
      return e;
    }
    if (_unreadOnly) _passed = 0;
    replaceItems([
      for (final item in items) item.asRead(),
    ], totalChange: _unreadOnly ? -total : 0);
    return null;
  }

  /// Kayıt sunucudaki listeden çıkıyor; arkasındakiler bir sıra öne kayar.
  void _leftServerList() {
    _removed++;
    if (_passed > 0) _passed--;
  }

  void _remove(AppNotification item) => replaceItems([
    for (final other in items)
      if (other.id != item.id) other,
  ], totalChange: _counts(item) ? -1 : 0);

  /// Üstteki toplam bu kaydı sayıyor mu?
  bool _counts(AppNotification item) => !_unreadOnly || !item.isRead;
}
