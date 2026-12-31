import 'package:itops_mobile/services/token_storage.dart';

/// Testler için bellek içi token deposu (gerçek Keystore'a dokunmaz).
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this.token]);

  String? token;

  /// Güvenli depoya yazılamayan telefon.
  bool failOnWrite = false;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async {
    if (failOnWrite) throw Exception('depoya yazılamadı');
    this.token = token;
  }

  @override
  Future<void> delete() async => token = null;
}
