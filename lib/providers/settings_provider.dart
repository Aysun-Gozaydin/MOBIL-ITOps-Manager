import 'package:flutter/material.dart';

import '../services/settings_storage.dart';

/// Telefondaki tercihler: tanıtımın görüldüğü bilgisi (FR-68) ve tema (FR-54).
/// Telefona aittir, kişiye değil; çıkışta silinmez.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._storage);

  final SettingsStorage _storage;

  bool _introSeen = true;

  /// Okunana kadar ve okunamazsa true: tanıtım kimseyi uygulamadan alıkoymaz.
  bool get introSeen => _introSeen;

  ThemeMode _themeMode = ThemeMode.system;

  /// Seçilmediyse, okunamazsa veya kayıtlı değer tanınmazsa telefonun ayarı izlenir.
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    try {
      _introSeen = await _storage.readIntroSeen();
    } on Object {
      _introSeen = true;
    }
    try {
      final name = await _storage.readThemeMode();
      _themeMode = ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;
    } on Object {
      _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  /// Tema hemen değişir. Telefona yazılamazsa false döner; seçim uygulama kapanana kadar geçerlidir.
  Future<bool> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    try {
      await _storage.writeThemeMode(mode.name);
      return true;
    } on Object {
      return false;
    }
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
