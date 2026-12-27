import 'package:itops_mobile/services/settings_storage.dart';

class FakeSettingsStorage implements SettingsStorage {
  FakeSettingsStorage({this.introSeen = true, this.themeMode});

  bool introSeen;
  String? themeMode;
  bool failsToRead = false;
  bool failsToWrite = false;

  @override
  Future<bool> readIntroSeen() async =>
      failsToRead ? throw StateError('okunamadı') : introSeen;

  @override
  Future<void> writeIntroSeen() async =>
      failsToWrite ? throw StateError('yazılamadı') : introSeen = true;

  @override
  Future<String?> readThemeMode() async =>
      failsToRead ? throw StateError('okunamadı') : themeMode;

  @override
  Future<void> writeThemeMode(String name) async =>
      failsToWrite ? throw StateError('yazılamadı') : themeMode = name;
}
