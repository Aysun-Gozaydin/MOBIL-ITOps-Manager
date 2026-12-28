import 'package:flutter/foundation.dart';

import '../models/asset_category.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Kategori uçları (`/api/v1/asset-categories`). Okuma herkese açıktır, ADMIN ve IT_STAFF yazar.
/// Silme, pasife alma ve tek kayıt okuma ucu yoktur.
class CategoryRepository {
  CategoryRepository(this._api);

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Kategori eklenince veya güncellenince haber verir.
  Listenable get changes => _changes;

  /// Bütün kategoriler, ada göre (FR-15, FR-17, FR-55).
  Future<List<AssetCategory>> fetchAll() async =>
      parseList(await _api.get('/v1/asset-categories'), AssetCategory.fromJson);

  Future<AssetCategory> create(CategoryInput input) async =>
      _changed(await _api.post('/v1/asset-categories', data: _json(input)));

  Future<AssetCategory> update(int id, CategoryInput input) async =>
      _changed(await _api.put('/v1/asset-categories/$id', data: _json(input)));

  static Map<String, Object?> _json(CategoryInput input) => {
    'name': input.name.trim(),
    'specType': input.specType.apiValue,
    'maintenanceIntervalDays': input.maintenanceIntervalDays,
  };

  AssetCategory _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return parseObject(data, AssetCategory.fromJson);
  }
}
