import '../core/text_search.dart';
import '../core/user_rules.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../repositories/user_repository.dart';
import 'paged_list_provider.dart';

/// Kullanıcı listesinin araması ve süzgeçleri (FR-48).
typedef UserFilters = ({String query, AccountState? state, UserRole? role});

/// Kullanıcı listesinin durumu (FR-48). Uç bütün kullanıcıları tek seferde verir; arama ve süzgeç
/// telefonda uygulanır, yeni istek gitmez.
class UserListProvider extends PagedListProvider<User> {
  UserListProvider({
    required UserRepository repository,
    AccountState? initialState,
  }) : _repo = repository,
       _state = initialState,
       super(changes: repository.changes);

  static const UserFilters noFilters = (query: '', state: null, role: null);

  final UserRepository _repo;
  List<User> _all = const [];
  AccountState? _state;
  UserRole? _role;

  UserFilters get filters => (query: query, state: _state, role: _role);

  @override
  bool get isFiltered => filters != noFilters;

  void setState(AccountState? value) =>
      applyFilters((query: query, state: value, role: _role));

  void setRole(UserRole? value) =>
      applyFilters((query: query, state: _state, role: value));

  @override
  void setQuery(String text) =>
      applyFilters((query: text, state: _state, role: _role));

  /// Bütün süzgeçlerin yerine geçer: "Filtreleri temizle" ve "Geri al".
  void applyFilters(UserFilters filters) {
    replaceQuery(filters.query);
    _state = filters.state;
    _role = filters.role;
    // Liste henüz gelmediyse süzgeç, gelince uygulanır.
    final shown = _shown();
    replaceItems(shown, totalChange: shown.length - total);
  }

  @override
  int idOf(User item) => item.id;

  @override
  Future<ListSlice<User>> fetchSlice(Object? cursor) async {
    _all = await _repo.fetchAll();
    final shown = _shown();
    return (items: shown, total: shown.length, next: null);
  }

  /// Süzülmüş liste: onay bekleyenler üstte, kalanlar backend sırasıyla.
  List<User> _shown() {
    final wanted = foldForSearch(query);
    final matching = [
      for (final user in _all)
        if ((_state == null || AccountState.of(user) == _state) &&
            (_role == null || user.role == _role) &&
            foldForSearch(
              '${user.fullName} ${user.email} ${user.jobTitle ?? ''}',
            ).contains(wanted))
          user,
    ];
    bool isPending(User user) => user.accountStatus == AccountStatus.pending;
    return [
      ...matching.where(isPending),
      ...matching.where((user) => !isPending(user)),
    ];
  }
}
