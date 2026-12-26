import 'package:itops_mobile/services/settings_storage.dart';

class FakeSettingsStorage implements SettingsStorage {
  FakeSettingsStorage({this.introSeen = true});

  bool introSeen;
  bool failsToRead = false;
  bool failsToWrite = false;

  @override
  Future<bool> readIntroSeen() async =>
      failsToRead ? throw StateError('okunamadı') : introSeen;

  @override
  Future<void> writeIntroSeen() async =>
      failsToWrite ? throw StateError('yazılamadı') : introSeen = true;
}
