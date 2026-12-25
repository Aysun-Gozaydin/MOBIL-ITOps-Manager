import 'package:flutter/foundation.dart';

import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/asset_event.dart';
import '../models/enums.dart';
import '../models/page_result.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Cihaz uçları (`/api/v1/assets`) ve kategori seçim listesi.
/// Silme yoktur: backend'de ucu bulunmaz, cihaz emekliye ayrılır (FR-19).
class AssetRepository {
  AssetRepository(this._api);

  static const pageSize = 20;

  /// Backend'in izin verdiği en büyük sayfa.
  static const _maxPageSize = 100;

  /// Seri numarasının sınırı; daha uzun kod hiçbir cihaza ait olamaz.
  static const maxCodeLength = 100;

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Bir cihaz eklenince veya değişince haber verir; açık olan liste kendini yeniler (iş kuralı 9).
  Listenable get changes => _changes;

  /// Bütün cihazlar; yalnızca ADMIN ve IT_STAFF (FR-13, FR-15). Boş filtre gönderilmez.
  Future<PageResult<AssetListItem>> fetchAssets({
    int page = 0,
    int size = pageSize,
    String query = '',
    AssetStatus? status,
    int? categoryId,
  }) async {
    final q = query.trim();
    final data = await _api.get(
      '/v1/assets',
      query: {
        'page': page,
        'size': size,
        if (q.isNotEmpty) 'q': q,
        'status': ?status?.apiValue,
        'categoryId': ?categoryId,
      },
    );
    return parseObject(
      data,
      (json) => PageResult.fromJson(json, AssetListItem.fromJson),
    );
  }

  /// Oturumdaki kullanıcıya zimmetli cihazlar; sayfasız (FR-14).
  Future<List<AssetListItem>> fetchMyAssets() async =>
      parseList(await _api.get('/v1/assets/my'), AssetListItem.fromJson);

  /// Etiketi veya seri numarası [code] olan cihaz; yoksa null (FR-62, iş kuralı 12 ve 13).
  /// Backend "içinde geçen" kayıtları döner, tam eşleşen burada seçilir. [inAllAssets] false ise
  /// yalnızca kullanıcının kendi cihazlarına bakılır.
  Future<AssetListItem?> findByCode(
    String code, {
    required bool inAllAssets,
  }) async {
    final wanted = code.trim().toLowerCase();
    if (wanted.isEmpty || wanted.length > maxCodeLength) return null;
    final assets = inAllAssets
        ? (await fetchAssets(query: code, size: _maxPageSize)).content
        : await fetchMyAssets();
    return assets
            .where((a) => a.assetTag.toLowerCase() == wanted)
            .firstOrNull ??
        assets
            .where((a) => a.serialNumber?.toLowerCase() == wanted)
            .firstOrNull;
  }

  /// Cihaz detayı; EMPLOYEE başkasının cihazında 403 alır (FR-16).
  Future<AssetDetail> fetchAsset(int id) async =>
      _detail(await _api.get('/v1/assets/$id'));

  /// Yeni cihaz her zaman "Müsait" başlar (FR-17).
  Future<AssetDetail> createAsset(int categoryId, AssetInput input) async =>
      _changed(
        await _api.post('/v1/assets', data: input.toCreateJson(categoryId)),
      );

  /// Bütün alanların yerine geçer; kategori ve durum burada değişmez (FR-18).
  Future<AssetDetail> updateAsset(int id, AssetInput input) async =>
      _changed(await _api.put('/v1/assets/$id', data: input.toUpdateJson()));

  /// Elle durum değiştirme: Müsait, Arızalı veya Emekli (FR-19).
  Future<AssetDetail> changeStatus(int id, AssetStatus status) async =>
      _changed(
        await _api.patch(
          '/v1/assets/$id/status',
          data: {'status': status.apiValue},
        ),
      );

  /// Yeni konum; öncekinin bitişini backend yazar (FR-20). Yalnızca ADMIN.
  Future<void> addLocation(
    int id, {
    required String building,
    String floor = '',
    String room = '',
    String note = '',
  }) async {
    String? orNull(String text) => text.trim().isEmpty ? null : text.trim();
    await _api.post(
      '/v1/assets/$id/locations',
      data: {
        'building': building.trim(),
        'floor': orNull(floor),
        'room': orNull(room),
        'note': orNull(note),
      },
    );
    _changes.value++;
  }

  /// Yaşam döngüsü olayları, en yeni üstte; ADMIN ve IT_STAFF (FR-21).
  Future<List<AssetEvent>> fetchTimeline(int id) async =>
      parseList(await _api.get('/v1/assets/$id/timeline'), AssetEvent.fromJson);

  Future<List<AssetCategory>> fetchCategories() async =>
      parseList(await _api.get('/v1/asset-categories'), AssetCategory.fromJson);

  AssetDetail _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return _detail(data);
  }

  static AssetDetail _detail(Object? data) =>
      parseObject(data, AssetDetail.fromJson);
}
