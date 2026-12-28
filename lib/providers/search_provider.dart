import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/asset.dart';
import '../models/assignment.dart';
import '../models/maintenance.dart';
import '../models/maintenance_filters.dart';
import '../models/page_result.dart';
import '../models/ticket.dart';
import '../repositories/asset_repository.dart';
import '../repositories/assignment_repository.dart';
import '../repositories/maintenance_repository.dart';
import '../repositories/ticket_repository.dart';
import 'paged_list_provider.dart';

/// Genel aramada bir kayıt türünün sonucu: ilk kayıtlar, toplam ve kendi durumu.
class SearchGroup<T> {
  SearchGroup._(this._fetch);

  final Future<PageResult<T>> Function(String query) _fetch;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<T> _items = const [];
  int _total = 0;

  ViewStatus get status => _status;
  AppException? get error => _error;
  List<T> get items => _items;
  int get total => _total;

  void _startLoading() {
    _status = ViewStatus.loading;
    _error = null;
  }
}

/// Genel aramanın durumu (FR-71): dört liste ucu birlikte aranır, her grup kendi cevabıyla dolar.
class SearchProvider extends ChangeNotifier {
  SearchProvider({
    required AssetRepository assetRepo,
    required TicketRepository ticketRepo,
    required AssignmentRepository assignmentRepo,
    required MaintenanceRepository maintenanceRepo,
    required DateTime Function() now,
  }) : assets = SearchGroup._(
         (q) => assetRepo.fetchAssets(size: groupSize, query: q),
       ),
       tickets = SearchGroup._(
         (q) => ticketRepo.fetchTickets(size: groupSize, query: q),
       ),
       assignments = SearchGroup._(
         (q) => assignmentRepo.fetchAssignments(size: groupSize, query: q),
       ),
       maintenance = SearchGroup._(
         (q) => maintenanceRepo.fetchPage(
           size: groupSize,
           filters: MaintenanceFilters(query: q),
           now: now(),
         ),
       ),
       _changes = Listenable.merge([
         assetRepo.changes,
         ticketRepo.changes,
         assignmentRepo.changes,
         maintenanceRepo.changes,
       ]) {
    _changes.addListener(_refresh);
  }

  static const minLength = 2;

  /// Grup başına gösterilen kayıt.
  static const groupSize = 5;

  final SearchGroup<AssetListItem> assets;
  final SearchGroup<TicketItem> tickets;
  final SearchGroup<Assignment> assignments;
  final SearchGroup<MaintenanceItem> maintenance;
  final Listenable _changes;

  late final List<SearchGroup<Object>> _groups = [
    assets,
    tickets,
    assignments,
    maintenance,
  ];

  String _query = '';
  Timer? _timer;
  bool _disposed = false;

  /// Son aramanın numarası. Geç gelen eski cevap, numarası tutmadığı için yok sayılır.
  int _searchId = 0;

  /// Sonuçları gösterilen metin; aranacak kadar uzun metin yoksa boş.
  String get query => _query;

  bool get isEmpty => _groups.every((g) => g.status == ViewStatus.empty);

  /// Bağlantı yoksa dört ayrı mesaj yerine tek hata gösterilir.
  AppException? get networkError =>
      _groups.every((g) => g.error?.type == AppErrorType.network)
      ? _groups.first.error
      : null;

  void setQuery(String text) {
    final query = text.trim();
    _timer?.cancel();
    if (query == _query) return;
    if (query.length < minLength) {
      _searchId++;
      _query = '';
      _notify();
      return;
    }
    _timer = Timer(PagedListProvider.searchDelay, () {
      _query = query;
      retryAll();
    });
  }

  void retryAll() {
    _searchId++;
    _groups.forEach(retry);
  }

  void retry(SearchGroup<Object> group) {
    group._startLoading();
    _notify();
    unawaited(_load(group));
  }

  /// Sonuçtan açılan kayıt değişince satırı eski kalmasın; ekrandaki sonuçlar silinmez.
  void _refresh() {
    if (_query.isEmpty) return;
    _searchId++;
    _groups.map(_load).forEach(unawaited);
  }

  Future<void> _load<T>(SearchGroup<T> group) async {
    final id = _searchId;
    try {
      final page = await group._fetch(_query);
      if (id != _searchId) return;
      group
        .._items = page.content
        .._total = page.totalElements
        .._error = null
        .._status = page.content.isEmpty ? ViewStatus.empty : ViewStatus.data;
    } on AppException catch (e) {
      // Yenileme hatasında önceki sonuç kalır.
      if (id != _searchId || group.status != ViewStatus.loading) return;
      group
        .._error = e
        .._status = ViewStatus.error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_refresh);
    _timer?.cancel();
    super.dispose();
  }
}
