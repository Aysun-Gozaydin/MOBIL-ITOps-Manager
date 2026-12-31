import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/models/user.dart';
import 'package:itops_mobile/repositories/auth_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import 'in_memory_token_storage.dart';
import 'sample_user.dart';

/// Cevaplarını testin belirlediği sahte auth deposu. Her alan bir ucun davranışıdır.
class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository()
    : super(
        ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
          tokenStorage: InMemoryTokenStorage(),
        ),
      );

  /// Çağrılan uçlar, sırasıyla.
  final List<String> calls = [];

  Future<String> Function() onLogin = () async => 'yeni-token';
  Future<String> Function() onRegister = () async => 'Başvuru bilgisi';
  Future<User> Function() onFetchMe = () async => sampleUser();

  /// Yeni parolaya bağlı token'ı döner.
  Future<String> Function() onChangePassword = () async => 'yenilenen-token';
  Future<void> Function() onLogout = () async {};

  /// Verilmezse sunucu gibi davranır: boş metin telefonu siler.
  Future<User> Function(String phone)? onUpdatePhone;

  String? lastEmail;
  final List<String> phones = [];

  @override
  Future<String> login({required String email, required String password}) {
    calls.add('login');
    lastEmail = email;
    return onLogin();
  }

  @override
  Future<String> register({required String email, required String password}) {
    calls.add('register');
    lastEmail = email;
    return onRegister();
  }

  @override
  Future<User> fetchMe() {
    calls.add('me');
    return onFetchMe();
  }

  @override
  Future<User> updatePhone(String phone) async {
    calls.add('updatePhone');
    phones.add(phone);
    final custom = onUpdatePhone;
    if (custom != null) return custom(phone);
    final saved = phone.trim();
    final updated = await onFetchMe();
    final user = User.fromJson({
      ...userJson(role: updated.role.apiValue),
      'phone': saved.isEmpty ? null : saved,
    });
    onFetchMe = () async => user;
    return user;
  }

  @override
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    calls.add('changePassword');
    return onChangePassword();
  }

  @override
  Future<void> logout() {
    calls.add('logout');
    return onLogout();
  }
}
