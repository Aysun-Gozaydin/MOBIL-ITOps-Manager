import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../models/asset.dart';
import '../models/enums.dart';
import '../repositories/asset_repository.dart';

enum AssetScanStatus { reading, searching, notFound, error }

/// QR / barkod okutmanın durumu (FR-62). Kamera yalnızca [AssetScanStatus.reading] iken açıktır.
class AssetScanProvider extends ChangeNotifier {
  AssetScanProvider({
    required AssetRepository repository,
    required UserRole role,
  }) : _repo = repository,
       searchesAll = can(role, AppAction.assetListAll);

  final AssetRepository _repo;

  /// Yetkisi olmayan rolde kod yalnızca kullanıcının kendi cihazlarında aranır.
  final bool searchesAll;

  AssetScanStatus _status = AssetScanStatus.reading;
  AppException? _error;
  String _code = '';
  bool _disposed = false;

  AssetScanStatus get status => _status;
  AppException? get error => _error;

  /// Son aranan kod.
  String get code => _code;

  /// Kameradan gelen kod. Kamera aynı kodu saniyede birkaç kez bildirir; ilki aranır, gerisi atılır.
  Future<AssetListItem?> onRead(String code) async =>
      _status == AssetScanStatus.reading && code.trim().isNotEmpty
      ? search(code)
      : null;

  /// Cihazı bulursa döner. Bulamazsa veya hata olursa null döner, nedeni [status] söyler.
  Future<AssetListItem?> search(String code) async {
    if (_status == AssetScanStatus.searching) return null;
    _code = code.trim();
    _error = null;
    _set(AssetScanStatus.searching);
    try {
      final asset = await _repo.findByCode(_code, inAllAssets: searchesAll);
      // Bulununca durum değişmez: detay açılana kadar kamera yeniden açılmasın.
      if (asset == null) _set(AssetScanStatus.notFound);
      return asset;
    } on AppException catch (e) {
      _error = e;
      _set(AssetScanStatus.error);
      return null;
    }
  }

  /// "Yeniden okut"
  void restart() => _set(AssetScanStatus.reading);

  void _set(AssetScanStatus status) {
    _status = status;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
