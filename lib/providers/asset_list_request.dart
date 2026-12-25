import 'package:flutter/foundation.dart';

import '../models/enums.dart';

/// Ana sayfadaki durum kartından cihaz listesine giden istek (FR-12, iş kuralı 10).
/// Sekme açık kaldığı ve `go_router` açık sekmeye yeni parametre iletmediği için adresle taşınmaz.
class AssetListRequest extends ChangeNotifier {
  AssetStatus? _status;

  /// Listeyi [status] ile açar; null ise bütün cihazlar.
  void open(AssetStatus? status) {
    _status = status;
    notifyListeners();
  }

  /// İsteği verir ve siler: sonra açılan liste (örneğin başka kullanıcınınki) onu görmez.
  AssetStatus? take() {
    final status = _status;
    _status = null;
    return status;
  }
}
