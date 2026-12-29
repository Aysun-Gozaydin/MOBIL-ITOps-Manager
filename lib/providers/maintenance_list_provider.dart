import '../models/enums.dart';
import '../models/maintenance.dart';
import '../models/maintenance_filters.dart';
import '../repositories/maintenance_repository.dart';
import '../services/list_cache.dart';
import 'paged_list_provider.dart';

/// Bakım listesinin durumu (FR-37). Süzgeçleri backend uygular, telefonda süzülmez.
class MaintenanceListProvider extends PagedListProvider<MaintenanceItem> {
  MaintenanceListProvider({
    required MaintenanceRepository repository,
    required this._now,
    required MaintenanceFilters filters,
    ListCache? cache,
  }) : _repo = repository,
       _filters = filters,
       super(
         changes: repository.changes,
         query: filters.query,
         copy: cache?.copyOf(
           'maintenance',
           toJson: (item) => item.toCacheJson(),
           fromJson: MaintenanceItem.fromJson,
         ),
       );

  final MaintenanceRepository _repo;

  /// Geciken ve yaklaşan süzgecinin saati; testte sabitlenir.
  final DateTime Function() _now;

  /// Arama metni burada tutulmaz, ortak sınıftadır.
  MaintenanceFilters _filters;

  MaintenanceFilters get filters => _filters.copyWith(query: query);

  @override
  bool get isFiltered => !filters.isEmpty;

  /// Liste "Açık" süzgeciyle açılır.
  @override
  bool get isOpeningView =>
      filters.status == MaintenanceFilters.initial().status &&
      filters.copyWith(status: () => null).isEmpty;

  void setStatus(MaintenanceStatusFilter? value) {
    if (value == _filters.status) return;
    applyFilters(filters.copyWith(status: () => value));
  }

  void setType(MaintenanceType? value) {
    if (value == _filters.type) return;
    applyFilters(filters.copyWith(type: () => value));
  }

  void setMine(bool value) {
    if (value == _filters.mine) return;
    applyFilters(filters.copyWith(mine: value));
  }

  /// Bütün cihazların bakımları.
  void clearAsset() => applyFilters(filters.copyWith(assetId: () => null));

  /// Bütün süzgeçlerin yerine geçer: "Filtreleri temizle" ve "Geri al".
  void applyFilters(MaintenanceFilters filters) {
    replaceQuery(filters.query);
    _filters = filters;
    load();
  }

  @override
  int idOf(MaintenanceItem item) => item.id;

  @override
  Future<ListSlice<MaintenanceItem>> fetchSlice(Object? cursor) async {
    final page = await _repo.fetchPage(
      page: cursor as int? ?? 0,
      filters: filters,
      now: _now(),
    );
    return (
      items: page.content,
      total: page.totalElements,
      next: page.hasNext ? page.page + 1 : null,
    );
  }
}
