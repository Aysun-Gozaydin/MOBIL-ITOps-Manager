import 'package:flutter/foundation.dart';

import '../models/assignment.dart';
import '../models/page_result.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Zimmet uçları (`/api/v1/assignments`). Zimmet silinmez; karşılığı iadedir.
class AssignmentRepository {
  AssignmentRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Zimmet eklenince veya değişince haber verir. Zimmet cihazın durumunu da değiştirdiği için
  /// cihaz ekranları da bunu dinler (iş kuralı 11).
  Listenable get changes => _changes;

  /// Bütün zimmetler; yalnızca ADMIN ve IT_STAFF (FR-22). Boş filtre gönderilmez.
  /// [active]: true aktif, false geçmiş, null hepsi.
  Future<PageResult<Assignment>> fetchAssignments({
    int page = 0,
    int size = pageSize,
    String query = '',
    bool? active,
    int? employeeId,
  }) async {
    final q = query.trim();
    final data = await _api.get(
      '/v1/assignments',
      query: {
        'page': page,
        'size': size,
        if (q.isNotEmpty) 'q': q,
        'active': ?active,
        'employeeId': ?employeeId,
      },
    );
    return parseObject(
      data,
      (json) => PageResult.fromJson(json, Assignment.fromJson),
    );
  }

  /// Oturumdaki kullanıcının zimmetleri, sayfasız; aktifler önce (FR-23).
  Future<List<Assignment>> fetchMine() async =>
      parseList(await _api.get('/v1/assignments/my'), Assignment.fromJson);

  /// EMPLOYEE başkasının zimmetinde 403 alır (FR-23).
  Future<Assignment> fetchAssignment(int id) async =>
      _parse(await _api.get('/v1/assignments/$id'));

  /// Cihazı bugüne kadar kullananlar; yalnızca ADMIN ve IT_STAFF (FR-23).
  Future<List<Assignment>> fetchAssetHistory(int assetId) async => parseList(
    await _api.get('/v1/assets/$assetId/assignments'),
    Assignment.fromJson,
  );

  Future<Assignment> assign(AssignInput input) async =>
      _changed(await _api.post('/v1/assignments', data: input.toJson()));

  /// Teslimi yalnızca cihazı alan kişi onaylar (FR-25).
  Future<Assignment> acknowledge(int id) async =>
      _changed(await _api.post('/v1/assignments/$id/acknowledge'));

  Future<Assignment> returnAsset(int id, ReturnInput input) async => _changed(
    await _api.post('/v1/assignments/$id/return', data: input.toJson()),
  );

  /// Eski zimmeti kapatır ve yeni sahibinin **yeni** zimmetini döner (FR-27).
  Future<Assignment> transfer(int id, TransferInput input) async => _changed(
    await _api.post('/v1/assignments/$id/transfer', data: input.toJson()),
  );

  Assignment _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return _parse(data);
  }

  static Assignment _parse(Object? data) =>
      parseObject(data, Assignment.fromJson);
}
