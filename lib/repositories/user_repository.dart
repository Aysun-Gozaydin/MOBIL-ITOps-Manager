import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Kullanıcı uçları (`/api/v1/users`). ADMIN ve IT_STAFF okur, yalnızca ADMIN değiştirir.
/// Kullanıcı silinmez, hesabı kapatılır.
class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Hesap açılınca, rolü veya durumu değişince haber verir.
  Listenable get changes => _changes;

  /// Bütün kullanıcılar, soyadı sırasıyla. Uç sayfasızdır; arama ve süzgeç almaz (FR-48).
  Future<List<User>> fetchAll() async =>
      parseList(await _api.get('/v1/users'), User.fromJson);

  Future<User> fetchUser(int id) async =>
      parseObject(await _api.get('/v1/users/$id'), User.fromJson);

  /// Hesap onay beklemeden açılır; kişi ilk girişte parolasını değiştirir (FR-52).
  Future<User> create({
    required int employeeId,
    required UserRole role,
    required String temporaryPassword,
  }) async => _changed(
    await _api.post(
      '/v1/users',
      data: {
        'employeeId': employeeId,
        'role': role.apiValue,
        'temporaryPassword': temporaryPassword,
      },
    ),
  );

  Future<User> changeRole(int id, UserRole role) async => _changed(
    await _api.patch('/v1/users/$id/role', data: {'role': role.apiValue}),
  );

  /// Onay ve yeniden açma `ACTIVE`, ret ve kapatma `DISABLED` gönderir (FR-49, FR-51).
  Future<User> changeStatus(int id, AccountStatus status) async => _changed(
    await _api.patch('/v1/users/$id/status', data: {'status': status.apiValue}),
  );

  User _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return parseObject(data, User.fromJson);
  }
}
