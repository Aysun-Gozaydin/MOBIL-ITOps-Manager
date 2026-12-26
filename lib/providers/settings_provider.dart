import 'package:flutter/foundation.dart';

import '../services/settings_storage.dart';

/// Telefondaki tercihler. Şimdilik yalnızca tanıtımın görüldüğü bilgisi (FR-68).
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._storage);

  final SettingsStorage _storage;

  bool _introSeen = true;

  /// Okunana kadar ve okunamazsa true: tanıtım kimseyi uygulamadan alıkoymaz.
  bool get introSeen => _introSeen;

  Future<void> load() async {
    try {
      _introSeen = await _storage.readIntroSeen();
    } on Object {
      _introSeen = true;
    }
    notifyListeners();
  }

  /// Bellekteki değer hemen değişir. Yazılamazsa tanıtım sonraki açılışta yeniden çıkabilir.
  Future<void> markIntroSeen() async {
    if (_introSeen) return;
    _introSeen = true;
    notifyListeners();
    try {
      await _storage.writeIntroSeen();
    } on Object {
      // Kullanıcının yapabileceği bir şey yok; akış sürer.
    }
  }
}
