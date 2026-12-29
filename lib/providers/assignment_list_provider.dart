import '../core/permissions.dart';
import '../models/assignment.dart';
import '../models/assignment_filters.dart';
import '../models/user.dart';
import '../repositories/assignment_repository.dart';
import '../services/list_cache.dart';
import 'paged_list_provider.dart';

/// Zimmet listesinin durumu. Yetkisi olan rol bütün zimmetleri sayfa sayfa görür (FR-22);
/// diğerleri yalnızca kendi zimmetlerini, tek liste halinde (FR-23).
class AssignmentListProvider extends PagedListProvider<Assignment> {
  AssignmentListProvider({
    required AssignmentRepository repository,
    required User user,
    String? initialFilter,
    String initialQuery = '',
    ListCache? cache,
  }) : this._(
         repository,
         user,
         AssignmentFilters.initial(
           showsAll: can(user.role, AppAction.assignmentListAll),
           name: initialFilter,
           query: initialQuery,
         ),
         cache,
       );

  AssignmentListProvider._(
    this._repo,
    this._user,
    AssignmentFilters filters,
    ListCache? cache,
  ) : showsAll = can(_user.role, AppAction.assignmentListAll),
      _state = filters.state,
      _mine = filters.mine,
      super(
        changes: _repo.changes,
        query: filters.query,
        copy: cache?.copyOf(
          'assignments',
          toJson: (item) => item.toCacheJson(),
          fromJson: Assignment.fromJson,
        ),
      );

  final AssignmentRepository _repo;
  final User _user;
  final bool showsAll;

  AssignmentStateFilter? _state;
  bool _mine;

  /// Kendi zimmetlerinin süzülmemiş hali: filtre değişince yeniden istenmez.
  List<Assignment>? _own;
  bool _reusesOwn = false;
  bool _isFromServer = true;

  AssignmentFilters get filters =>
      AssignmentFilters(query: query, state: _state, mine: _mine);

  @override
  bool get isFiltered => !filters.isEmpty;

  /// Bütün zimmetleri gören rolde liste "Aktif" süzgeciyle açılır.
  @override
  bool get isOpeningView =>
      query.isEmpty &&
      !_mine &&
      _state == AssignmentFilters.initial(showsAll: showsAll).state;

  @override
  bool get isFromServer => _isFromServer;

  void setState(AssignmentStateFilter? value) {
    if (value == _state) return;
    applyFilters(AssignmentFilters(query: query, state: value, mine: _mine));
  }

  void setMine(bool value) {
    if (value == _mine) return;
    applyFilters(AssignmentFilters(query: query, state: _state, mine: value));
  }

  /// Bütün filtrelerin yerine geçer: "Filtreleri temizle" ve "Geri al".
  void applyFilters(AssignmentFilters filters) {
    replaceQuery(filters.query);
    _state = filters.state;
    _mine = filters.mine;
    _reusesOwn = true;
    load();
  }

  @override
  int idOf(Assignment item) => item.id;

  @override
  Future<ListSlice<Assignment>> fetchSlice(Object? cursor) async {
    if (!showsAll) return _fetchOwn();
    final page = await _repo.fetchAssignments(
      page: cursor as int? ?? 0,
      query: query,
      active: switch (_state) {
        AssignmentStateFilter.active => true,
        AssignmentStateFilter.past => false,
        _ => null,
      },
      employeeId: _mine ? _user.employeeId : null,
    );
    return (
      items: page.content,
      total: page.totalElements,
      next: page.hasNext ? page.page + 1 : null,
    );
  }

  /// `/assignments/my` filtre almaz; süzme telefonda yapılır.
  Future<ListSlice<Assignment>> _fetchOwn() async {
    final reused = _reusesOwn ? _own : null;
    _reusesOwn = false;
    final own = reused ?? await _repo.fetchMine();
    _own = own;
    _isFromServer = reused == null;
    final items = own.where((a) => _state?.matches(a) ?? true).toList();
    return (items: items, total: items.length, next: null);
  }
}
