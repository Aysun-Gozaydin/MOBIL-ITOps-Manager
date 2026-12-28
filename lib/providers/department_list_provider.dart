import '../core/app_exception.dart';
import '../models/department.dart';
import '../repositories/department_repository.dart';
import '../repositories/employee_repository.dart';
import 'paged_list_provider.dart';

/// Departman listesinin durumu (FR-57). Uç sayfasızdır; süzgeç telefonda uygulanır.
class DepartmentListProvider extends PagedListProvider<Department> {
  DepartmentListProvider({required this._departments, required this._employees})
    : super(changes: _departments.changes);

  final DepartmentRepository _departments;
  final EmployeeRepository _employees;
  List<Department> _all = const [];
  Map<int, int>? _employeeCounts;
  bool? _activeFilter;

  /// Seçilen durum; null ise hepsi.
  bool? get activeFilter => _activeFilter;

  @override
  bool get isFiltered => _activeFilter != null;

  /// Departmandaki aktif çalışan sayısı; çalışanlar alınamadıysa null.
  int? employeeCountOf(Department department) {
    final counts = _employeeCounts;
    return counts == null ? null : counts[department.id] ?? 0;
  }

  void setActiveFilter(bool? value) {
    _activeFilter = value;
    // Liste henüz gelmediyse süzgeç, gelince uygulanır.
    final shown = _shown();
    replaceItems(shown, totalChange: shown.length - total);
  }

  @override
  int idOf(Department item) => item.id;

  @override
  Future<ListSlice<Department>> fetchSlice(Object? cursor) async {
    // Birlikte istenir. `.wait` kullanılmaz: hatayı kendi türüne sarar, liste bunu tanımaz.
    final counts = _countEmployees();
    _all = await _departments.fetchAll();
    _employeeCounts = await counts;
    final shown = _shown();
    return (items: shown, total: shown.length, next: null);
  }

  /// Sayı ek bilgidir; gelmezse liste yine açılır.
  Future<Map<int, int>?> _countEmployees() async {
    try {
      return await _employees.countActiveByDepartment();
    } on AppException {
      return null;
    }
  }

  /// Pasifler en altta, kendi içinde backend sırasıyla.
  List<Department> _shown() => [
    if (_activeFilter != false) ..._all.where((d) => d.active),
    if (_activeFilter != true) ..._all.where((d) => !d.active),
  ];
}
