import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../services/api_client.dart';
import '../services/token_storage.dart';

/// Oturumun durumu. `unknown`: açılıştaki kontrol henüz bitmedi.
enum AuthStatus { unknown, signedOut, signedIn }

/// Oturumun tek sahibi (docs/modules/auth.md). Uygulama açık kaldıkça yaşar.
/// Ekranlar yönlendirme yapmaz: durum değişince router kendisi yönlendirir.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthRepository repository,
    required TokenStorage tokenStorage,
  }) : _repo = repository,
       _storage = tokenStorage;

  final AuthRepository _repo;
  final TokenStorage _storage;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;
  String? _sessionMessage;

  AuthStatus get status => _status;

  /// Oturumdaki kullanıcı; oturum yoksa null.
  User? get user => _user;

  /// Oturum kendiliğinden kapandıysa giriş ekranında gösterilecek açıklama (FR-07).
  String? get sessionMessage => _sessionMessage;

  bool get mustChangePassword => _user?.mustChangePassword ?? false;

  /// API istemcisinin oturumla ilgili bildirimlerini dinler.
  void attachTo(ApiClient apiClient) {
    apiClient
      ..onSessionExpired = _expireSession
      ..onPasswordChangeRequired = _requirePasswordChange;
  }

  /// Açılışta saklı token'ı sınar (FR-06). Ağ ve sunucu hatasını fırlatır; o durumda token silinmez.
  Future<void> restoreSession() async {
    String? token;
    try {
      token = await _storage.read();
    } on Object {
      // Depo okunamıyor (örnek: bozulmuş anahtar): eski kayıt silinir, yeniden giriş istenir.
      await _deleteToken();
    }
    if (token == null || token.isEmpty) {
      _setSignedOut();
      return;
    }
    try {
      _setSignedIn(await _repo.fetchMe());
    } on AppException catch (e) {
      if (e.type != AppErrorType.sessionExpired) rethrow;
      await _deleteToken();
      _expireSession();
    }
  }

  /// Giriş yapar (FR-01): token alınır, saklanır, sahibi sorulur.
  /// Son adım başarısızsa token silinir; yarım oturum kalmaz.
  Future<void> login({required String email, required String password}) async {
    _sessionMessage = null; // eski "süre doldu" mesajı yeni hatayla karışmasın
    notifyListeners();
    final token = await _repo.login(email: email, password: password);
    try {
      await _storage.write(token);
      _setSignedIn(await _repo.fetchMe());
    } on Object {
      await _deleteToken();
      _setSignedOut();
      rethrow;
    }
  }

  /// Parolayı değiştirir (FR-04, FR-05). Sunucu eski token'ı artık reddeder; oturum, cevapla gelen
  /// yeni token ile sürer ve yeniden giriş gerekmez.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final userId = _user?.id;
    final token = await _repo.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    // Bu sırada çıkış yapıldıysa oturum geri açılmaz.
    if (userId == null || _user?.id != userId) return;
    try {
      await _storage.write(token);
    } on Object {
      // Parola değişti ama yeni token saklanamadı: eldeki geçersiz, yeniden giriş gerekir.
      await _deleteToken();
      _expireSession();
      return;
    }
    // Oturumda bir şey değişmediyse bildirim gönderilmez: router sayfa yığınını yeniden kurar ve
    // o sırada kapanan parola ekranını geri getirir.
    if (!mustChangePassword) return;
    _user = _user?.withMustChangePassword(false);
    notifyListeners();
  }

  /// Oturumdaki kullanıcıyı sunucudan yeniler (Profil'de aşağı çekme). Hatada eski bilgiler kalır.
  Future<void> refreshUser() async => applyUser(await _repo.fetchMe());

  /// Telefonu kaydeder (FR-53). Dönen kullanıcı, açık panel kapandıktan sonra [applyUser] ile
  /// uygulanır: oturum değişince router yığını yeniden kurar ve kapanan panel geri gelebilir.
  Future<User> updatePhone(String phone) => _repo.updatePhone(phone);

  /// Aynı kişinin güncel bilgisi. Bu sırada çıkış yapıldıysa veya başkası girdiyse yok sayılır.
  void applyUser(User user) {
    if (_user?.id != user.id) return;
    _user = user;
    notifyListeners();
  }

  /// Çıkış yapar (FR-08). Sunucunun cevabı beklenmez, internet yokken de çalışır.
  Future<void> logout() async {
    unawaited(_repo.logout().catchError((Object _) {}));
    await _deleteToken();
    _setSignedOut();
  }

  void _setSignedIn(User user) {
    _status = AuthStatus.signedIn;
    _user = user;
    _sessionMessage = null;
    notifyListeners();
  }

  void _setSignedOut({String? message}) {
    _status = AuthStatus.signedOut;
    _user = null;
    _sessionMessage = message;
    notifyListeners();
  }

  void _expireSession() =>
      _setSignedOut(message: AppErrorMessages.sessionExpired);

  void _requirePasswordChange() {
    _user = _user?.withMustChangePassword(true);
    notifyListeners();
  }

  Future<void> _deleteToken() async {
    try {
      await _storage.delete();
    } on Object {
      // Silinemeyen token açılışta /auth/me ile yeniden sınanır.
    }
  }
}
