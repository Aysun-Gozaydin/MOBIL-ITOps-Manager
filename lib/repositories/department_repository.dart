import 'package:flutter/foundation.dart';

import '../models/department.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Departman uçları (`/api/v1/departments`). Okuma herkese açıktır, yalnızca ADMIN yazar.
class DepartmentRepository {
  DepartmentRepository(this._api);

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Departman eklenince, güncellenince veya durumu değişince haber verir.
  Listenable get changes => _changes;

  /// Cihaz formundaki seçim listesi: yalnızca aktif departmanlar (FR-17, FR-18).
  Future<List<Department>> fetchActive() async => parseList(
    await _api.get('/v1/departments', query: {'active': true}),
    Department.fromJson,
  );

  /// Aktif ve pasif bütün departmanlar, ada göre (FR-57).
  Future<List<Department>> fetchAll() async =>
      parseList(await _api.get('/v1/departments'), Department.fromJson);

  Future<Department> create(String name, String? description) async => _changed(
    await _api.post('/v1/departments', data: _json(name, description)),
  );

  /// Gönderilmeyen açıklama silinir; iki alan da her zaman gider (FR-58).
  Future<Department> update(int id, String name, String? description) async =>
      _changed(
        await _api.put('/v1/departments/$id', data: _json(name, description)),
      );

  /// Aktif çalışanı olan departman pasife alınamaz: 409 (FR-59).
  Future<Department> changeStatus(int id, {required bool active}) async =>
      _changed(
        await _api.patch(
          '/v1/departments/$id/status',
          data: {'active': active},
        ),
      );

  static Map<String, Object?> _json(String name, String? description) {
    final text = description?.trim() ?? '';
    return {'name': name.trim(), 'description': text.isEmpty ? null : text};
  }

  Department _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return parseObject(data, Department.fromJson);
  }
}
