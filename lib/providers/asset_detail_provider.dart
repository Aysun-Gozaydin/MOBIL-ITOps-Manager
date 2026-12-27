import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/asset.dart';
import '../models/enums.dart';
import '../repositories/asset_repository.dart';

/// Cihaz detayının durumu (FR-16).
class AssetDetailProvider extends ChangeNotifier {
  AssetDetailProvider({
    required AssetRepository repository,
    required this.assetId,
    required this._assignmentChanges,
  }) : _repo = repository {
    // Zimmet, iade ve devir cihazın durumunu ve sahibini değiştirir.
    _assignmentChanges.addListener(refresh);
  }

  final AssetRepository _repo;
  final Listenable _assignmentChanges;
  final int assetId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  AssetDetail? _asset;

  ViewStatus get status => _status;
  AppException? get error => _error;
  AssetDetail? get asset => _asset;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      _asset = await _repo.fetchAsset(assetId);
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
      _asset = await _repo.fetchAsset(assetId);
      _notify();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  bool _isChanging = false;

  /// Durum isteği sürüyor: düğme kilitlidir, ikinci istek gitmez.
  bool get isChanging => _isChanging;

  /// Elle durum değiştirme (FR-19). Başarılıysa ekranda sunucunun döndürdüğü kayıt gösterilir.
  Future<AppException?> changeStatus(AssetStatus status) async {
    if (_isChanging) return null;
    _isChanging = true;
    _notify();
    try {
      _asset = await _repo.changeStatus(assetId, status);
      return null;
    } on AppException catch (e) {
      return e;
    } finally {
      _isChanging = false;
      _notify();
    }
  }

  /// Düzenleme formunun döndürdüğü güncel kayıt.
  void show(AssetDetail updated) {
    _asset = updated;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _assignmentChanges.removeListener(refresh);
    super.dispose();
  }
}
