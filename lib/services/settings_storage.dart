import 'package:shared_preferences/shared_preferences.dart';

/// Telefonda saklanan tercihler. Gizli bilgi ve kullanıcı bilgisi yazılmaz (docs/03).
abstract interface class SettingsStorage {
  Future<bool> readIntroSeen();
  Future<void> writeIntroSeen();
}

class PrefsSettingsStorage implements SettingsStorage {
  static const _introSeen = 'intro_seen';

  final _prefs = SharedPreferencesAsync();

  @override
  Future<bool> readIntroSeen() async =>
      await _prefs.getBool(_introSeen) ?? false;

  @override
  Future<void> writeIntroSeen() => _prefs.setBool(_introSeen, true);
}
