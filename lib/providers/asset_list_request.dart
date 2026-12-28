import 'package:flutter/foundation.dart';

import '../models/enums.dart';

/// Ana sayfadaki durum kartından (FR-12, iş kuralı 10) veya genel aramadan (FR-71) cihaz listesine
/// giden istek. Sekme açık kaldığı ve `go_router` açık sekmeye yeni parametre iletmediği için
/// adresle taşınmaz.
class AssetListRequest extends ChangeNotifier {
  static const _none = (status: null, query: '');

  ({AssetStatus? status, String query}) _asked = _none;

  /// Listeyi yalnızca bu süzgeçle açar; [status] null ise bütün cihazlar.
  void open(AssetStatus? status, {String query = ''}) {
    _asked = (status: status, query: query);
    notifyListeners();
  }

  /// İsteği verir ve siler: sonra açılan liste (örneğin başka kullanıcınınki) onu görmez.
  ({AssetStatus? status, String query}) take() {
    final asked = _asked;
    _asked = _none;
    return asked;
  }
}
