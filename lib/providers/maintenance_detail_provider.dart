import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/enums.dart';
import '../models/maintenance.dart';
import '../repositories/maintenance_repository.dart';

/// Bakım detayının durumu (FR-37) ve durum değişikliği (FR-39). Ekranda her zaman sunucunun
/// döndürdüğü kayıt gösterilir.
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
  bool _isChanging = false;

  ViewStatus get status => _status;
  AppException? get error => _error;
  MaintenanceDetail? get detail => _detail;

  /// Durum isteği sürüyor: düğmeler kilitlidir, ikinci istek gitmez.
  bool get isChanging => _isChanging;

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

  /// Başarılıysa null, değilse hata döner.
  Future<AppException?> changeStatus(MaintenanceStatus status) async {
    if (_isChanging) return null;
    _isChanging = true;
    _notify();
    try {
      _detail = await _repo.changeStatus(maintenanceId, status);
      return null;
    } on AppException catch (e) {
      return e;
    } finally {
      _isChanging = false;
      _notify();
    }
  }

  /// Kayıt düzenleme formunda değişti. Bu ekranın kendi işleminde güncel kayıt zaten cevapta gelir.
  void _onChanged() {
    if (!_isChanging) refresh();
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
