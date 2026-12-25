import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/asset.dart';
import '../repositories/asset_repository.dart';

/// Cihaz detayının durumu (FR-16).
class AssetDetailProvider extends ChangeNotifier {
  AssetDetailProvider({
    required AssetRepository repository,
    required this.assetId,
  }) : _repo = repository;

  final AssetRepository _repo;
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

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
