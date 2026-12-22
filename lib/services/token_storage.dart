import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Oturum token'ının saklandığı yer (docs/03 "Oturum ve token saklama", NFR-06).
/// Parola hiçbir yerde saklanmaz; rol ve kullanıcı bilgisi diske yazılmaz.
abstract interface class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Android Keystore ile şifrelenen güvenli depo (`flutter_secure_storage`).
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}
