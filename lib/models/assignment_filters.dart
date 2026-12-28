import 'assignment.dart';

/// Zimmet listesinin durum filtresi.
enum AssignmentStateFilter {
  /// Yalnızca kendi zimmetlerini görende: backend'in listede böyle bir parametresi yoktur.
  pending('Onay bekleyen'),
  active('Aktif'),
  past('Geçmiş');

  const AssignmentStateFilter(this.label);

  final String label;

  bool matches(Assignment assignment) => switch (this) {
    pending => assignment.state == AssignmentState.pending,
    active => assignment.state.isActive,
    past => !assignment.state.isActive,
  };
}

/// Zimmet listesinin araması ve filtreleri (FR-22, FR-23).
class AssignmentFilters {
  const AssignmentFilters({this.query = '', this.state, this.mine = false});

  /// Listenin ilk hali. [name] adresteki `?filter=` değeridir: `pending`, `active`, `past` veya
  /// `all`. Verilmezse bütün zimmetleri gören rolde "Aktif", kendi zimmetlerini görende hepsi.
  /// [query] genel aramadan gelen metindir; yalnızca arama kutusu olan listede geçerlidir.
  factory AssignmentFilters.initial({
    required bool showsAll,
    String? name,
    String query = '',
  }) {
    final text = showsAll ? query.trim() : '';
    if (name == 'all') return AssignmentFilters(query: text);
    final asked = AssignmentStateFilter.values.asNameMap()[name];
    final isUsable = asked != null && optionsFor(showsAll).contains(asked);
    return AssignmentFilters(
      query: text,
      state: isUsable
          ? asked
          : showsAll
          ? AssignmentStateFilter.active
          : null,
    );
  }

  /// Rolün seçebileceği durumlar.
  static List<AssignmentStateFilter> optionsFor(bool showsAll) => [
    if (!showsAll) AssignmentStateFilter.pending,
    AssignmentStateFilter.active,
    AssignmentStateFilter.past,
  ];

  final String query;
  final AssignmentStateFilter? state;

  /// Yönetici ve BT personelinin kendi zimmetleri.
  final bool mine;

  bool get isEmpty => query.isEmpty && state == null && !mine;
}
