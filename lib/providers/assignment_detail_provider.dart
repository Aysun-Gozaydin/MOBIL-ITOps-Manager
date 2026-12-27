import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/assignment.dart';
import '../repositories/assignment_repository.dart';

/// Zimmet detayının durumu (FR-23) ve teslim onayı (FR-25). İşlemden sonra sunucunun döndürdüğü
/// kayıt gösterilir, ekranda tahmini değer tutulmaz (iş kuralı 11).
class AssignmentDetailProvider extends ChangeNotifier {
  AssignmentDetailProvider({
    required AssignmentRepository repository,
    required this.assignmentId,
  }) : _repo = repository {
    _repo.changes.addListener(_onChanged);
  }

  final AssignmentRepository _repo;
  final int assignmentId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  Assignment? _assignment;
  bool _isAcknowledging = false;

  ViewStatus get status => _status;
  AppException? get error => _error;
  Assignment? get assignment => _assignment;

  /// Onay isteği sürüyor: düğme kilitlidir, ikinci istek gitmez.
  bool get isAcknowledging => _isAcknowledging;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      _assignment = await _repo.fetchAssignment(assignmentId);
      _status = ViewStatus.data;
    } on AppException catch (e) {
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  /// Aşağı çekerek yenileme. Hata olursa eski bilgi kalır ve hata döner.
  Future<AppException?> refresh() async {
    try {
      _assignment = await _repo.fetchAssignment(assignmentId);
      _notify();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  /// Başarılıysa null, değilse hata döner.
  Future<AppException?> acknowledge() async {
    if (_isAcknowledging) return null;
    _isAcknowledging = true;
    _notify();
    try {
      _assignment = await _repo.acknowledge(assignmentId);
      return null;
    } on AppException catch (e) {
      return e;
    } finally {
      _isAcknowledging = false;
      _notify();
    }
  }

  /// İade formunun döndürdüğü güncel kayıt.
  void show(Assignment updated) {
    _assignment = updated;
    _notify();
  }

  /// Kayıt başka ekranda değişti. Bu ekranın kendi işleminde güncel kayıt zaten cevapta gelir.
  void _onChanged() {
    if (!_isAcknowledging) refresh();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repo.changes.removeListener(_onChanged);
    super.dispose();
  }
}
