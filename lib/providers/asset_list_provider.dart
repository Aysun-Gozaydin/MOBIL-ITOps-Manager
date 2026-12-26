import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../core/view_status.dart';
import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/enums.dart';
import '../models/page_result.dart';
import '../repositories/asset_repository.dart';

typedef AssetFilters = ({
  String query,
  AssetStatus? status,
  AssetCategory? category,
});

/// Cihaz listesinin durumu. Yetkisi olan rol bütün cihazları sayfa sayfa görür (FR-13, FR-15);
/// diğerleri yalnızca kendi cihazlarını, sayfasız ve filtresiz (FR-14).
class AssetListProvider extends ChangeNotifier {
  AssetListProvider({
    required AssetRepository repository,
    required UserRole role,
    AssetStatus? status,
  }) : _repo = repository,
       _statusFilter = status,
       showsAll = can(role, AppAction.assetListAll) {
    _repo.changes.addListener(refresh);
  }

  /// Yazma bu kadar durunca arama isteği gider.
  static const searchDelay = Duration(milliseconds: 400);

  final AssetRepository _repo;
  final bool showsAll;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<AssetListItem> _items = const [];
  List<AssetCategory> _categories = const [];
  int _total = 0;
  int _page = 0;
  bool _hasMore = false;
  bool _isLoadingMore = false;
  AppException? _loadMoreError;

  String _query = '';
  AssetStatus? _statusFilter;
  AssetCategory? _categoryFilter;

  Timer? _searchTimer;
  bool _disposed = false;

  /// Son isteğin numarası. Geç gelen eski cevap, numarası tutmadığı için yok sayılır.
  int _requestId = 0;

  ViewStatus get status => _status;
  AppException? get error => _error;
  List<AssetListItem> get items => _items;

  /// Filtredeki kategoriler; yüklenemediyse boştur ve filtre gösterilmez.
  List<AssetCategory> get categories => _categories;
  int get total => _total;
  bool get hasMore => _hasMore;
  AppException? get loadMoreError => _loadMoreError;
  AssetStatus? get statusFilter => _statusFilter;
  AssetCategory? get categoryFilter => _categoryFilter;
  bool get isFiltered =>
      _query.isNotEmpty || _statusFilter != null || _categoryFilter != null;

  /// İlk yükleme, "Tekrar dene" ve filtre değişimi: ilk sayfadan başlar.
  Future<void> load() async {
    _searchTimer?.cancel();
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    if (showsAll && _categories.isEmpty) unawaited(_loadCategories());
    final id = ++_requestId;
    try {
      await _fetchFirstPage(id);
    } on AppException catch (e) {
      if (id != _requestId) return;
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata olursa eski liste kalır ve hata döner.
  Future<AppException?> refresh() async {
    if (showsAll && _categories.isEmpty) unawaited(_loadCategories());
    final id = ++_requestId;
    try {
      await _fetchFirstPage(id);
      _notify();
      return null;
    } on AppException catch (e) {
      return id == _requestId ? e : null;
    }
  }

  /// Sonraki sayfa. Hata olursa yüklenenler kalır; [retry] ile yeniden denenir.
  Future<void> loadMore({bool retry = false}) async {
    if (!_hasMore || _isLoadingMore || (_loadMoreError != null && !retry)) {
      return;
    }
    _isLoadingMore = true;
    _loadMoreError = null;
    _notify();
    final id = _requestId;
    try {
      final result = await _fetchPage(_page + 1);
      if (id != _requestId) return;
      // Araya yeni kayıt girdiyse son sayfanın cihazı yeniden gelebilir; bir kez gösterilir.
      final known = {for (final item in _items) item.id};
      _items = [
        ..._items,
        for (final item in result.content)
          if (!known.contains(item.id)) item,
      ];
      _page = result.page;
      _total = result.totalElements;
      _hasMore = result.hasNext;
    } on AppException catch (e) {
      if (id != _requestId) return;
      _loadMoreError = e;
    } finally {
      if (id == _requestId) {
        _isLoadingMore = false;
        _notify();
      }
    }
  }

  void setQuery(String text) {
    final query = text.trim();
    _searchTimer?.cancel();
    if (query == _query) return;
    _searchTimer = Timer(searchDelay, () {
      _query = query;
      load();
    });
  }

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
      (query: _query, status: _statusFilter, category: _categoryFilter);

  void applyFilters(AssetFilters filters) {
    _query = filters.query;
    _statusFilter = filters.status;
    _categoryFilter = filters.category;
    load();
  }

  /// Listedeki kaydırma işlemi (FR-75). Başarılı olunca liste kendiliğinden yenilenir.
  Future<AppException?> changeStatus(int id, AssetStatus status) async {
    try {
      await _repo.changeStatus(id, status);
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  /// Arama ve kategoriyi temizler, yalnızca [status] durumundakileri gösterir; null ise hepsini.
  void showOnly(AssetStatus? status) =>
      applyFilters((query: '', status: status, category: null));

  Future<void> _fetchFirstPage(int id) async {
    final List<AssetListItem> items;
    final int total;
    final bool hasMore;
    if (showsAll) {
      final result = await _fetchPage(0);
      items = result.content;
      total = result.totalElements;
      hasMore = result.hasNext;
    } else {
      items = await _repo.fetchMyAssets();
      total = items.length;
      hasMore = false;
    }
    if (id != _requestId) return;
    _items = items;
    _total = total;
    _hasMore = hasMore;
    _page = 0;
    _isLoadingMore = false;
    _loadMoreError = null;
    _status = items.isEmpty ? ViewStatus.empty : ViewStatus.data;
  }

  Future<PageResult<AssetListItem>> _fetchPage(int page) => _repo.fetchAssets(
    page: page,
    query: _query,
    status: _statusFilter,
    categoryId: _categoryFilter?.id,
  );

  /// Kategoriler yalnızca filtre içindir; gelmezse liste yine çalışır, yenilemede tekrar denenir.
  Future<void> _loadCategories() async {
    try {
      _categories = await _repo.fetchCategories();
      _notify();
    } on AppException {
      // Filtre gösterilmez.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repo.changes.removeListener(refresh);
    _searchTimer?.cancel();
    super.dispose();
  }
}
