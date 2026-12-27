import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../repositories/notification_repository.dart';
import 'auth_provider.dart';

/// Menüdeki okunmamış bildirim sayısı (FR-42). Uygulama açık kaldıkça yaşar, oturumu dinler.
/// Yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır.
class NotificationBadgeProvider extends ChangeNotifier {
  NotificationBadgeProvider({
    required NotificationRepository repository,
    required this._auth,
  }) : _repo = repository {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final NotificationRepository _repo;
  final AuthProvider _auth;

  bool _isActive = false;
  int _unread = 0;

  /// Son isteğin sırası: daha eski istekten (veya önceki oturumdan) gelen cevap yok sayılır.
  int _lastRequest = 0;

  int get unread => _unread;

  final _reloads = ValueNotifier<int>(0);

  /// Bildirim listesinin yenilenmesi gereken anlar ([refreshAll]).
  Listenable get reloads => _reloads;

  /// Bildirimler sekmesine girilince ve uygulama arka plandan dönünce: sayı ve açık liste tazelenir.
  void refreshAll() {
    _reloads.value++;
    refresh();
  }

  /// Okundu yapma isteğinin cevabı kalan sayıyı taşır; sayı için ayrıca istek gitmez (FR-43).
  /// İsteğin hatası çağırana döner.
  Future<void> follow(Future<int> Function() request) async {
    final id = ++_lastRequest;
    final count = await request();
    if (id == _lastRequest) _setUnread(count);
  }

  /// Sayıyı yeniden alır. Oturum yoksa veya parola değişimi zorunluysa istek atmaz.
  Future<void> refresh() async {
    if (!_isActive) return;
    final request = ++_lastRequest;
    try {
      final count = await _repo.fetchUnreadCount();
      if (request == _lastRequest) _setUnread(count);
    } on AppException {
      // Sessiz: süresi dolan oturumu ApiClient zaten kapatır.
    }
  }

  void _onAuthChanged() {
    final isActive =
        _auth.status == AuthStatus.signedIn && !_auth.mustChangePassword;
    if (isActive == _isActive) return;
    _isActive = isActive;
    if (isActive) {
      refresh();
    } else {
      _lastRequest++;
      _setUnread(0);
    }
  }

  void _setUnread(int value) {
    if (value == _unread) return;
    _unread = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _lastRequest++;
    _auth.removeListener(_onAuthChanged);
    _reloads.dispose();
    super.dispose();
  }
}
