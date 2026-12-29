import 'dart:async';

import '../core/app_exception.dart';
import '../core/app_motion.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';
import '../services/list_cache.dart';
import 'notification_badge_provider.dart';
import 'paged_list_provider.dart';

/// Bildirim listesinin durumu (FR-41, FR-43, FR-44). Kendi işlemlerimiz listeyi baştan yüklemez.
///
/// Backend silineni geri getiremez. "Geri al" bu yüzden isteği geciktirerek çalışır: satır hemen
/// kalkar, istek [AppMotion.undoWindow] sonra gider (iş kuralı 3 ve 10).
class NotificationListProvider extends PagedListProvider<AppNotification> {
  NotificationListProvider({
    required NotificationRepository repository,
    required this._badge,
    this.onDeleteFailed,
    ListCache? cache,
  }) : _repo = repository,
       super(
         changes: _badge.reloads,
         copy: cache?.copyOf(
           'notifications',
           toJson: (item) => item.toCacheJson(),
           fromJson: AppNotification.fromJson,
         ),
       );

  final NotificationRepository _repo;
  final NotificationBadgeProvider _badge;

  /// Silme isteği başarısız oldu, satır yerine kondu.
  final void Function(AppException error)? onDeleteFailed;

  /// Listeden kalkmış ama isteği henüz gitmemiş bildirim; "Geri al" bunun içindir.
  AppNotification? _pending;
  Timer? _undoTimer;

  /// İsteği gönderilmiş, cevabı beklenen silmeler.
  final Map<int, AppNotification> _deleting = {};

  /// Silinenler: isteği daha önce atılmış bir liste cevabı onları geri getirmesin.
  final Set<int> _deleted = {};

  bool _unreadOnly = false;

  /// Bu ekranda okundu yapılanlar: isteği daha önce atılmış bir liste cevabı onları geri çevirmesin.
  final Set<int> _read = {};

  /// Sunucudaki listede kaç kayıt geçildi? Sonraki sayfa buradan bulunur (iş kuralı 7).
  int _passed = 0;

  /// Sunucudaki listeden çıkardığımız kayıt sayısı.
  int _removed = 0;

  bool get unreadOnly => _unreadOnly;

  AppNotification? get pendingDelete => _pending;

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
    // Yoldaki silmeler bu cevaptan önce de sonra da işlenebilir; çıkarılmış sayılır.
    final removedBefore = _removed - _deleting.length;
    final result = await _repo.fetchNotifications(
      page: page,
      unreadOnly: _unreadOnly,
    );
    // İstek sürerken çıkarılanlar da düşülür: fazlası yalnızca tekrar getirir, eksiği kayıt atlatır.
    _passed =
        (page + 1) * NotificationRepository.pageSize -
        (_removed - removedBefore);
    // Sunucuda duran ama ekranda gösterilmeyenler toplamdan düşülür.
    final hidden = [?_pending, ..._deleting.values];
    final hiddenIds = {..._deleted, for (final item in hidden) item.id};
    return (
      items: [
        for (final item in result.content)
          if (!hiddenIds.contains(item.id))
            _read.contains(item.id) ? item.asRead() : item,
      ],
      total: result.totalElements - hidden.where(_counts).length,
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
    _pending = _pending?.asRead();
    replaceItems([
      for (final item in items) item.asRead(),
    ], totalChange: _unreadOnly ? -total : 0);
    return null;
  }

  /// Satırı hemen kaldırır, isteği geciktirir (FR-44). Bekleyen başka silme varsa o şimdi gider.
  void delete(AppNotification item) {
    commitPendingDelete();
    _pending = item;
    _undoTimer = Timer(AppMotion.undoWindow, commitPendingDelete);
    _remove(item);
  }

  /// "Geri al": istek hiç gitmez, satır yerine döner.
  void undoDelete() {
    final item = _pending;
    if (item == null) return;
    _undoTimer?.cancel();
    _pending = null;
    _putBack(item);
  }

  /// Bekleyen silmeyi beklemeden gönderir: süre dolunca, yeni silmede ve uygulama görünmez olunca.
  /// Bekleyen yoksa bir şey yapmaz, bu yüzden aynı silme iki kez gitmez.
  Future<void> commitPendingDelete() async {
    final item = _pending;
    if (item == null) return;
    _undoTimer?.cancel();
    _pending = null;
    _deleting[item.id] = item;
    if (_counts(item)) _leftServerList();
    notify();
    try {
      await _repo.delete(item.id);
      _deleting.remove(item.id);
      _deleted.add(item.id);
    } on AppException catch (e) {
      _deleting.remove(item.id);
      _putBack(item);
      onDeleteFailed?.call(e);
      return;
    }
    // Silme cevabında kalan okunmamış sayısı yoktur.
    await _badge.refresh();
  }

  /// Satırı tarih sırasındaki yerine koyar.
  void _putBack(AppNotification item) {
    if (items.any((other) => other.id == item.id)) return;
    final index = items.indexWhere((other) => _isNewer(item, other));
    replaceItems(
      [...items]..insert(index < 0 ? items.length : index, item),
      totalChange: _counts(item) ? 1 : 0,
    );
  }

  /// Backend'in sırası: en yeni üstte, aynı anda üretilenlerde büyük numara önce.
  static bool _isNewer(AppNotification a, AppNotification b) {
    final byTime = a.createdAt.compareTo(b.createdAt);
    return byTime == 0 ? a.id > b.id : byTime > 0;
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

  /// Çıkışta bekleyen silme gönderilmez, bildirim durur.
  @override
  void dispose() {
    _undoTimer?.cancel();
    _pending = null;
    super.dispose();
  }
}
