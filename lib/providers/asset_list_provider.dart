import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/enums.dart';
import '../repositories/asset_repository.dart';
import '../repositories/category_repository.dart';
import '../services/list_cache.dart';
import 'paged_list_provider.dart';

typedef AssetFilters = ({
  String query,
  AssetStatus? status,
  AssetCategory? category,
});

/// Cihaz listesinin durumu. Yetkisi olan rol bütün cihazları sayfa sayfa görür (FR-13, FR-15);
/// diğerleri yalnızca kendi cihazlarını, sayfasız ve filtresiz (FR-14).
class AssetListProvider extends PagedListProvider<AssetListItem> {
  AssetListProvider({
    required AssetRepository repository,
    required this._categoryRepo,
    required UserRole role,
    AssetStatus? status,
    super.query,
    Listenable? relatedChanges,
    ListCache? cache,
  }) : _repo = repository,
       _statusFilter = status,
       showsAll = can(role, AppAction.assetListAll),
       super(
         // Zimmet, iade ve bakım cihazın durumunu değiştirir.
         changes: Listenable.merge([repository.changes, relatedChanges]),
         copy: cache?.copyOf(
           'assets',
           toJson: (item) => item.toCacheJson(),
           fromJson: AssetListItem.fromJson,
         ),
       );

  final AssetRepository _repo;
  final CategoryRepository _categoryRepo;
  final bool showsAll;

  List<AssetCategory> _categories = const [];
  AssetStatus? _statusFilter;
  AssetCategory? _categoryFilter;

  /// Filtredeki kategoriler; yüklenemediyse boştur ve filtre gösterilmez.
  List<AssetCategory> get categories => _categories;
  AssetStatus? get statusFilter => _statusFilter;
  AssetCategory? get categoryFilter => _categoryFilter;

  @override
  bool get isFiltered =>
      query.isNotEmpty || _statusFilter != null || _categoryFilter != null;

  void setStatusFilter(AssetStatus? value) {
    if (value == _statusFilter) return;
    _statusFilter = value;
    load();
  }

  void setCategoryFilter(AssetCategory? value) {
    if (value?.id == _categoryFilter?.id) return;
    _categoryFilter = value;
    load();
  }

  void clearFilters() => showOnly(null);

  /// Şimdiki filtreler; temizlemeden önce alınır, "Geri al" ile [applyFilters]'a verilir.
  AssetFilters get filters =>
      (query: query, status: _statusFilter, category: _categoryFilter);

  void applyFilters(AssetFilters filters) {
    replaceQuery(filters.query);
    _statusFilter = filters.status;
    _categoryFilter = filters.category;
    load();
  }

  /// Arama ve kategoriyi temizler, yalnızca [status] durumundakileri gösterir; null ise hepsini.
  void showOnly(AssetStatus? status) =>
      applyFilters((query: '', status: status, category: null));

  /// Listedeki kaydırma işlemi (FR-75). Başarılı olunca liste kendiliğinden yenilenir.
  Future<AppException?> changeStatus(int id, AssetStatus status) async {
    try {
      await _repo.changeStatus(id, status);
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  @override
  int idOf(AssetListItem item) => item.id;

  @override
  Future<ListSlice<AssetListItem>> fetchSlice(Object? cursor) async {
    if (!showsAll) {
      final items = await _repo.fetchMyAssets();
      return (items: items, total: items.length, next: null);
    }
    final page = await _repo.fetchAssets(
      page: cursor as int? ?? 0,
      query: query,
      status: _statusFilter,
      categoryId: _categoryFilter?.id,
    );
    return (
      items: page.content,
      total: page.totalElements,
      next: page.hasNext ? page.page + 1 : null,
    );
  }

  @override
  void onReload() {
    if (showsAll && _categories.isEmpty) unawaited(_loadCategories());
  }

  /// Kategoriler yalnızca filtre içindir; gelmezse liste yine çalışır, yenilemede tekrar denenir.
  Future<void> _loadCategories() async {
    try {
      _categories = await _categoryRepo.fetchAll();
      notify();
    } on AppException {
      // Filtre gösterilmez.
    }
  }
}
