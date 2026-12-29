import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../services/list_cache.dart';

/// Listenin bir parçası. [next] sonraki parçanın yeri; null ise liste bitti.
typedef ListSlice<T> = ({List<T> items, int total, Object? next});

/// Sayfalı listelerin ortak davranışı (docs/03 "Durum yönetimi"): ilk sayfa, sonraki sayfa,
/// yenileme, arama gecikmesi, tekrar eden kayıt ve geç gelen eski cevap.
/// Alt sınıf yalnızca isteği ([fetchSlice]) ve filtrelerini tanımlar.
abstract class PagedListProvider<T> extends ChangeNotifier {
  /// [changes] haber verince (kayıt eklendi veya değişti) liste kendini yeniler.
  /// [copy] verilirse son görülen liste telefonda saklanır ve internet yokken gösterilir (FR-63).
  PagedListProvider({required this._changes, this._query = '', this._copy}) {
    _changes.addListener(refresh);
    _copy?.isConnected?.addListener(_onConnectionChanged);
  }

  /// Yazma bu kadar durunca arama isteği gider.
  static const searchDelay = Duration(milliseconds: 400);

  final Listenable _changes;
  final ListCopy<T>? _copy;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<T> _items = const [];
  int _total = 0;
  Object? _next;
  bool _isLoadingMore = false;
  AppException? _loadMoreError;
  String _query;
  bool _isOffline = false;
  DateTime? _updatedAt;

  /// İlk sayfadan sonrası da yüklendi mi?
  bool _hasLoadedMore = false;

  /// İlk sayfanın cevabı bekleniyor.
  bool _isFetching = false;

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

  /// Son istekte sunucuya ulaşılamadı. Liste varsa güncel değildir; yazma işlemleri kapatılır.
  /// Yalnızca kopyası saklanan listelerde kullanılır.
  bool get isOffline => _isOffline;

  /// Ekrandaki satırların sunucudan alındığı zaman; kopyası saklanmayan listede null.
  DateTime? get updatedAt => _updatedAt;

  /// Arama veya filtre var mı? Boş listenin mesajını belirler.
  bool get isFiltered;

  /// Liste ilk açılıştaki halinde mi? Yalnızca bu hali saklanır ve internet yokken gösterilir.
  @protected
  bool get isOpeningView => !isFiltered;

  /// Son parça sunucudan mı geldi? Telefonda süzülen liste güncel sayılmaz.
  @protected
  bool get isFromServer => true;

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
    _isFetching = true;
    try {
      await _fetchFirst(id);
    } on AppException catch (e) {
      if (id != _requestId) return;
      await _showFailure(id, e);
    }
    if (id == _requestId) _isFetching = false;
    notify();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata olursa eski liste kalır ve hata döner.
  Future<AppException?> refresh() => _refresh();

  /// Başka bir istek sunucuya ulaşamadı veya yeniden ulaştı (FR-63). Kesilince liste güncel
  /// olmadığını söyler; bağlantı gelince kendini yeniler, kullanıcının kaydırdığı yer korunur.
  void _onConnectionChanged() {
    // Kendi isteği sürüyorsa sonucu zaten işlenecek.
    if (_isFetching || _isLoadingMore) return;
    if (_copy!.isConnected!.value) {
      if (_isOffline) unawaited(_refresh(keepsPlace: true));
    } else if (!_isOffline) {
      _isOffline = true;
      notify();
    }
  }

  Future<AppException?> _refresh({bool keepsPlace = false}) async {
    onReload();
    final id = ++_requestId;
    _isFetching = true;
    try {
      await _fetchFirst(id, keepsPlace: keepsPlace);
      if (id == _requestId) _isFetching = false;
      notify();
      return null;
    } on AppException catch (e) {
      if (id != _requestId) return null;
      if (_copy != null && !_canKeepRows(e)) {
        await _showFailure(id, e);
        if (id != _requestId) return null;
        _isFetching = false;
        notify();
        return e;
      }
      _isFetching = false;
      if (_copy != null) {
        _forgetIfForbidden(e);
        _isOffline = e.type == AppErrorType.network;
        notify();
      }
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
      _hasLoadedMore = true;
      _isOffline = false;
    } on AppException catch (e) {
      if (id != _requestId) return;
      if (_copy != null) _isOffline = e.type == AppErrorType.network;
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
    _saveCopy();
    notify();
  }

  /// Filtreler topluca değişirken arama metnini de değiştirir; yüklemeyi çağıran başlatır.
  @protected
  void replaceQuery(String text) => _query = text.trim();

  Future<void> _fetchFirst(int id, {bool keepsPlace = false}) async {
    final slice = await fetchSlice(null);
    if (id != _requestId) return;
    if (isFromServer) _isOffline = false;
    if (keepsPlace && (_hasLoadedMore || _isLoadingMore)) return;
    if (isFromServer) _updatedAt = _copy?.now();
    _items = slice.items;
    _total = slice.total;
    _next = slice.next;
    _isLoadingMore = false;
    _loadMoreError = null;
    _hasLoadedMore = false;
    _status = _items.isEmpty ? ViewStatus.empty : ViewStatus.data;
    _saveCopy();
  }

  /// Yenileme başarısız olunca ekrandaki satırlar kalabilir mi? Çevrimdışı gösterilen liste yalnızca
  /// ağ hatasında kalır: sunucu "yetkiniz yok" dediyse eski veri gösterilmez.
  bool _canKeepRows(AppException e) =>
      (_status == ViewStatus.data || _status == ViewStatus.empty) &&
      (!_isOffline || e.type == AppErrorType.network);

  /// Gösterilecek satır yok: ağ hatasında telefondaki kopya, o da yoksa hata durumu.
  Future<void> _showFailure(int id, AppException e) async {
    _forgetIfForbidden(e);
    _isOffline = _copy != null && e.type == AppErrorType.network;
    final saved = _isOffline && isOpeningView ? await _copy?.read() : null;
    if (id != _requestId) return;
    _isLoadingMore = false;
    _loadMoreError = null;
    if (saved == null) {
      _status = ViewStatus.error;
      _error = e;
      return;
    }
    _items = saved.items;
    _total = saved.total;
    _updatedAt = saved.savedAt;
    _next = null;
    _hasLoadedMore = false;
    _status = _items.isEmpty ? ViewStatus.empty : ViewStatus.data;
  }

  /// Yetkisi kalkan kullanıcının kopyası, internet kesilince de görünmesin.
  void _forgetIfForbidden(AppException e) {
    if (e.type == AppErrorType.forbidden) unawaited(_copy?.delete());
  }

  void _saveCopy() {
    final savedAt = _updatedAt;
    if (savedAt == null || !isOpeningView) return;
    unawaited(_copy?.write((items: _items, total: _total, savedAt: savedAt)));
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(refresh);
    _copy?.isConnected?.removeListener(_onConnectionChanged);
    _searchTimer?.cancel();
    super.dispose();
  }
}
