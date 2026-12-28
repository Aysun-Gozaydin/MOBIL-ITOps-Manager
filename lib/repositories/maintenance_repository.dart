import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/maintenance.dart';
import '../models/maintenance_filters.dart';
import '../models/page_result.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Bakım uçları (`/api/v1/maintenance`); yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır.
/// Bakım silinmez; yanlış plan iptal edilir.
class MaintenanceRepository {
  MaintenanceRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Bakım eklenince veya değişince haber verir. Bakım cihazın durumunu da değiştirdiği için
  /// cihaz ekranları da bunu dinler (iş kuralı 12).
  Listenable get changes => _changes;

  /// [now] gün süzgeçleri içindir; testte sabitlenir.
  Future<PageResult<MaintenanceItem>> fetchPage({
    int page = 0,
    int size = pageSize,
    required MaintenanceFilters filters,
    required DateTime now,
  }) async => parseObject(
    await _api.get(
      '/v1/maintenance',
      query: {'page': page, 'size': size, ...filters.toQuery(now)},
    ),
    (json) => PageResult.fromJson(json, MaintenanceItem.fromJson),
  );

  Future<MaintenanceDetail> fetchDetail(int id) async =>
      _parse(await _api.get('/v1/maintenance/$id'));

  /// Kayıt "Planlandı" olarak açılır (FR-38).
  Future<MaintenanceDetail> plan(MaintenancePlanInput input) async =>
      _changed(await _api.post('/v1/maintenance', data: input.toJson()));

  Future<MaintenanceDetail> update(
    int id,
    MaintenanceUpdateInput input,
  ) async =>
      _changed(await _api.put('/v1/maintenance/$id', data: input.toJson()));

  /// Cihazın durumunu da backend değiştirir (FR-39).
  Future<MaintenanceDetail> changeStatus(
    int id,
    MaintenanceStatus status,
  ) async => _changed(
    await _api.patch(
      '/v1/maintenance/$id/status',
      data: {'status': status.apiValue},
    ),
  );

  MaintenanceDetail _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return _parse(data);
  }

  static MaintenanceDetail _parse(Object? data) =>
      parseObject(data, MaintenanceDetail.fromJson);
}
