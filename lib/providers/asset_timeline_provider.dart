import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/asset_event.dart';
import '../repositories/asset_repository.dart';

/// Yaşam döngüsü bölümünün durumu (FR-21). Detaydan ayrı istektir: hatası sayfayı bozmaz.
class AssetTimelineProvider extends ChangeNotifier {
  AssetTimelineProvider({
    required AssetRepository repository,
    required this.assetId,
  }) : _repo = repository {
    // Konum gibi bir değişiklik geçmişe yeni olay ekler.
    _repo.changes.addListener(refresh);
  }

  final AssetRepository _repo;
  final int assetId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<AssetEvent> _events = const [];

  ViewStatus get status => _status;
  AppException? get error => _error;
  List<AssetEvent> get events => _events;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    await _fetch();
  }

  /// Sessiz yenileme: hata olursa ekrandaki olaylar kalır.
  Future<void> refresh() => _fetch(keepOnError: _status == ViewStatus.data);

  Future<void> _fetch({bool keepOnError = false}) async {
    try {
      _events = await _repo.fetchTimeline(assetId);
      _status = _events.isEmpty ? ViewStatus.empty : ViewStatus.data;
      _error = null;
    } on AppException catch (e) {
      if (keepOnError) return;
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repo.changes.removeListener(refresh);
    super.dispose();
  }
}
