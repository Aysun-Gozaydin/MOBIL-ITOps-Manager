import '../core/app_exception.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Kimlik doğrulama uçları (`/api/v1/auth`, docs/modules/auth.md).
/// Yalnızca isteği atar ve cevabı çevirir; token'ı saklamak AuthProvider'ın işidir.
class AuthRepository {
  AuthRepository(this._api);

  /// Giriş ekranında beklerken sunucu uyumuş olabilir (docs/03 "Sunucunun uyanması", istisna).
  static const wakeTimeout = Duration(seconds: 120);

  final ApiClient _api;

  /// Giriş yapar, token'ı döner (FR-01).
  Future<String> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/v1/auth/login',
      data: {'email': email.trim(), 'password': password},
      receiveTimeout: wakeTimeout,
    );
    return _tokenIn(data);
  }

  static String _tokenIn(Object? data) {
    final token = data is Map ? data['accessToken'] : null;
    if (token is! String || token.isEmpty) throw const AppException.server();
    return token;
  }

  /// Kayıt başvurusu yapar, ekranda gösterilecek backend cümlesini döner (FR-02, FR-03).
  Future<String> register({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/v1/auth/register',
      data: {'email': email.trim(), 'password': password},
      receiveTimeout: wakeTimeout,
    );
    final message = data is Map ? data['message'] : null;
    if (message is! String || message.isEmpty) {
      throw const AppException.server();
    }
    return message;
  }

  /// Token'ın sahibini döner (FR-06).
  Future<User> fetchMe() async =>
      parseObject(await _api.get('/v1/auth/me'), User.fromJson);

  /// Kendi telefonunu değiştirir, güncel kullanıcıyı döner (FR-53). Boş metin telefonu siler.
  /// Alan her zaman gönderilir: hiç yazılmazsa backend yine siler.
  Future<User> updatePhone(String phone) async => parseObject(
    await _api.put('/v1/auth/me', data: {'phone': phone.trim()}),
    User.fromJson,
  );

  /// Parolayı değiştirir (FR-04, FR-05). Sunucu önceki token'ları artık reddeder; oturumun süreceği
  /// yeni token'ı döner (docs/06 "Oturum yönetimi").
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => _tokenIn(
    await _api.post(
      '/v1/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    ),
  );

  /// Sunucuya çıkışı bildirir. Sunucu token'ı iptal etmez (docs/06 "Bilinen sınır").
  Future<void> logout() => _api.post('/v1/auth/logout');
}
