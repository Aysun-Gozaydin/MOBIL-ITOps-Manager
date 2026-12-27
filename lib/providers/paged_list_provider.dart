import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';

/// Listenin bir parçası. [next] sonraki parçanın yeri; null ise liste bitti.
typedef ListSlice<T> = ({List<T> items, int total, Object? next});

/// Sayfalı listelerin ortak davranışı (docs/03 "Durum yönetimi"): ilk sayfa, sonraki sayfa,
/// yenileme, arama gecikmesi, tekrar eden kayıt ve geç gelen eski cevap.
/// Alt sınıf yalnızca isteği ([fetchSlice]) ve filtrelerini tanımlar.
abstract class PagedListProvider<T> extends ChangeNotifier {
  /// [changes] haber verince (kayıt eklendi veya değişti) liste kendini yeniler.
  PagedListProvider({required this._changes, this._query = ''}) {
    _changes.addListener(refresh);
  }

  /// Yazma bu kadar durunca arama isteği gider.
  static const searchDelay = Duration(milliseconds: 400);

  final Listenable _changes;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<T> _items = const [];
  int _total = 0;
  Object? _next;
  bool _isLoadingMore = false;
  AppException? _loadMoreError;
  String _query;

  Timer? _searchTimer;
  bool _disposed = false;

  /// Son isteğin numarası. Geç gelen eski cevap, numarası tutmadığı için yok sayılır.
  int _requestId = 0;

  ViewStatus get status => _status;
  AppException? get error => _error;
  List<T> get items => _items;
  int get total => _total;
  bool get hasMore => _next != null;
  AppException? get loadMoreError => _loadMoreError;
  String get query => _query;

  /// Arama veya filtre var mı? Boş listenin mesajını belirler.
  bool get isFiltered;

  /// Listenin [cursor] ile gösterilen parçası; null ise başı.
  @protected
  Future<ListSlice<T>> fetchSlice(Object? cursor);

  /// Aynı kayıt iki sayfada gelirse tanımak için.
  @protected
  int idOf(T item);

  /// Her baştan yüklemede çağrılır; alt sınıf filtre seçeneklerini burada ister.
  @protected
  void onReload() {}

  /// İlk yükleme, "Tekrar dene" ve filtre değişimi: ilk sayfadan başlar.
  Future<void> load() async {
    _searchTimer?.cancel();
    _status = ViewStatus.loading;
    _error = null;
    notify();
    onReload();
    final id = ++_requestId;
    try {
      await _fetchFirst(id);
    } on AppException catch (e) {
      if (id != _requestId) return;
      _status = ViewStatus.error;
      _error = e;
    }
    notify();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata olursa eski liste kalır ve hata döner.
  Future<AppException?> refresh() async {
    onReload();
    final id = ++_requestId;
    try {
      await _fetchFirst(id);
      notify();
      return null;
    } on AppException catch (e) {
      if (id != _requestId) return null;
      if (_isLoadingMore) {
        // Beklenen sonraki sayfanın cevabı artık yok sayılır; gösterge dönüp kalmasın.
        _isLoadingMore = false;
        _loadMoreError = e;
        notify();
      }
      return e;
    }
  }

  /// Sonraki sayfa (NFR-09). Hata olursa yüklenenler kalır; [retry] ile yeniden denenir.
  Future<void> loadMore({bool retry = false}) async {
    if (!hasMore || _isLoadingMore || (_loadMoreError != null && !retry)) {
      return;
    }
    _isLoadingMore = true;
    _loadMoreError = null;
    notify();
    final id = _requestId;
    try {
      final slice = await fetchSlice(_next);
      if (id != _requestId) return;
      // Araya yeni kayıt girdiyse son sayfanın kaydı yeniden gelebilir; bir kez gösterilir.
      final known = {for (final item in _items) idOf(item)};
      _items = [
        ..._items,
        for (final item in slice.items)
          if (!known.contains(idOf(item))) item,
      ];
      _total = slice.total;
      _next = slice.next;
    } on AppException catch (e) {
      if (id != _requestId) return;
      _loadMoreError = e;
    } finally {
      if (id == _requestId) {
        _isLoadingMore = false;
        notify();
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

  /// Yüklenmiş satırları sunucuya sormadan değiştirir: okundu yapma, silme, geri koyma.
  /// Kullanıcı kaydırdığı yeri kaybetmez. Liste henüz gelmediyse bir şey yapmaz.
  @protected
  void replaceItems(List<T> items, {int totalChange = 0}) {
    if (_status != ViewStatus.data && _status != ViewStatus.empty) return;
    _items = items;
    _total = _total + totalChange;
    _status = items.isEmpty && !hasMore ? ViewStatus.empty : ViewStatus.data;
    notify();
  }

  /// Filtreler topluca değişirken arama metnini de değiştirir; yüklemeyi çağıran başlatır.
  @protected
  void replaceQuery(String text) => _query = text.trim();

  Future<void> _fetchFirst(int id) async {
    final slice = await fetchSlice(null);
    if (id != _requestId) return;
    _items = slice.items;
    _total = slice.total;
    _next = slice.next;
    _isLoadingMore = false;
    _loadMoreError = null;
    _status = _items.isEmpty ? ViewStatus.empty : ViewStatus.data;
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(refresh);
    _searchTimer?.cancel();
    super.dispose();
  }
}
