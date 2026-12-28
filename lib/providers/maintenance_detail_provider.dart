import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/maintenance.dart';
import '../repositories/maintenance_repository.dart';

/// Bakım detayının durumu (FR-37). Ekranda her zaman sunucunun döndürdüğü kayıt gösterilir.
class MaintenanceDetailProvider extends ChangeNotifier {
  MaintenanceDetailProvider({
    required MaintenanceRepository repository,
    required this.maintenanceId,
  }) : _repo = repository {
    _repo.changes.addListener(_onChanged);
  }

  final MaintenanceRepository _repo;
  final int maintenanceId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  MaintenanceDetail? _detail;

  ViewStatus get status => _status;
  AppException? get error => _error;
  MaintenanceDetail? get detail => _detail;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      _detail = await _repo.fetchDetail(maintenanceId);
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
      _detail = await _repo.fetchDetail(maintenanceId);
      _notify();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  /// Kayıt düzenleme formunda veya başka ekranda değişti.
  void _onChanged() => refresh();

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
