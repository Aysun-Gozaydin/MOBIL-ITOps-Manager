import '../models/enums.dart';
import '../models/page_result.dart';
import '../models/ticket.dart';
import '../models/ticket_filters.dart';
import '../repositories/ticket_repository.dart';
import '../services/list_cache.dart';
import 'paged_list_provider.dart';

/// Listenin kaldığı yer: hangi önceliğin kaçıncı sayfası. [others]: o an okunmayan önceliklerin
/// toplamı; sayaç her sayfada listenin tamamını gösterir.
typedef _Cursor = ({int priority, int page, int others});

/// Talep listesinin durumu (FR-28, FR-29). EMPLOYEE'ye backend yalnızca kendi taleplerini döner.
class TicketListProvider extends PagedListProvider<TicketItem> {
  TicketListProvider({
    required TicketRepository repository,
    TicketFilters filters = const TicketFilters(),
    ListCache? cache,
  }) : _repo = repository,
       _status = filters.status,
       _priority = filters.priority,
       _assignment = filters.assignment,
       super(
         changes: repository.changes,
         query: filters.query,
         copy: cache?.copyOf(
           'tickets',
           toJson: (item) => item.toCacheJson(),
           fromJson: TicketItem.fromJson,
         ),
       );

  final TicketRepository _repo;

  TicketStatusFilter? _status;
  TicketPriorityFilter? _priority;
  TicketAssignmentFilter? _assignment;

  TicketFilters get filters => TicketFilters(
    query: query,
    status: _status,
    priority: _priority,
    assignment: _assignment,
  );

  @override
  bool get isFiltered => !filters.isEmpty;

  void setStatus(TicketStatusFilter? value) {
    if (value == _status) return;
    _status = value;
    load();
  }

  void setPriority(TicketPriorityFilter? value) {
    if (value == _priority) return;
    _priority = value;
    load();
  }

  void setAssignment(TicketAssignmentFilter? value) {
    if (value == _assignment) return;
    _assignment = value;
    load();
  }

  /// Bütün filtrelerin yerine geçer: ana sayfa kartı, "Filtreleri temizle" ve "Geri al".
  void applyFilters(TicketFilters filters) {
    replaceQuery(filters.query);
    _status = filters.status;
    _priority = filters.priority;
    _assignment = filters.assignment;
    load();
  }

  @override
  int idOf(TicketItem item) => item.id;

  @override
  Future<ListSlice<TicketItem>> fetchSlice(Object? cursor) async {
    final priorities = _priority?.priorities ?? const <TicketPriority?>[null];
    if (cursor is _Cursor) {
      final page = await _fetch(priorities[cursor.priority], cursor.page);
      final hasOther = cursor.priority + 1 < priorities.length;
      return (
        items: page.content,
        total: page.totalElements + cursor.others,
        next: page.hasNext
            ? (
                priority: cursor.priority,
                page: page.page + 1,
                others: cursor.others,
              )
            // Bu öncelik bitti, sıradaki baştan okunur; bu kez biten "diğer" olur.
            : hasOther
            ? (
                priority: cursor.priority + 1,
                page: 0,
                others: page.totalElements,
              )
            : null,
      );
    }

    // Baştan: bütün önceliklerin ilk sayfası istenir, toplam ancak böyle bilinir.
    final pages = await Future.wait([
      for (final priority in priorities) _fetch(priority, 0),
    ]);
    final total = pages.fold(0, (sum, page) => sum + page.totalElements);
    final items = <TicketItem>[];
    for (final (index, page) in pages.indexed) {
      items.addAll(page.content);
      if (page.hasNext) {
        return (
          items: items,
          total: total,
          next: (priority: index, page: 1, others: total - page.totalElements),
        );
      }
    }
    return (items: items, total: total, next: null);
  }

  Future<PageResult<TicketItem>> _fetch(TicketPriority? priority, int page) =>
      _repo.fetchTickets(
        page: page,
        query: query,
        open: _status == TicketStatusFilter.unresolved,
        status: _status?.status,
        priority: priority,
        mine: _assignment == TicketAssignmentFilter.mine,
        unassigned: _assignment == TicketAssignmentFilter.unassigned,
      );
}
