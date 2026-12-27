import 'package:shared_preferences/shared_preferences.dart';

/// Telefonda saklanan tercihler. Gizli bilgi ve kullanıcı bilgisi yazılmaz (docs/03).
abstract interface class SettingsStorage {
  Future<bool> readIntroSeen();
  Future<void> writeIntroSeen();

  /// Seçilen temanın adı; hiç seçilmediyse null (FR-54).
  Future<String?> readThemeMode();
  Future<void> writeThemeMode(String name);
}

class PrefsSettingsStorage implements SettingsStorage {
  static const _introSeen = 'intro_seen';
  static const _themeMode = 'theme_mode';

  final _prefs = SharedPreferencesAsync();

  @override
  Future<bool> readIntroSeen() async =>
      await _prefs.getBool(_introSeen) ?? false;

  @override
  Future<void> writeIntroSeen() => _prefs.setBool(_introSeen, true);

  @override
  Future<String?> readThemeMode() => _prefs.getString(_themeMode);

  @override
  Future<void> writeThemeMode(String name) =>
      _prefs.setString(_themeMode, name);
}
