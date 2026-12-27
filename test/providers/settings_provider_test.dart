import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/providers/settings_provider.dart';

import '../fakes/fake_settings_storage.dart';

void main() {
  Future<SettingsProvider> load(FakeSettingsStorage storage) async {
    final settings = SettingsProvider(storage);
    await settings.load();
    return settings;
  }

  test('T16 kayıtlı tema okunur; yoksa veya bozuksa sistem (FR-54)', () async {
    for (final (saved, expected) in [
      (null, ThemeMode.system),
      ('system', ThemeMode.system),
      ('light', ThemeMode.light),
      ('dark', ThemeMode.dark),
      ('mavi', ThemeMode.system),
    ]) {
      final settings = await load(FakeSettingsStorage(themeMode: saved));
      expect(settings.themeMode, expected, reason: '$saved');
    }
  });

  test('T16 okunamazsa sistem; tanıtım da engel olmaz (FR-54)', () async {
    final settings = await load(
      FakeSettingsStorage(themeMode: 'dark', introSeen: false)
        ..failsToRead = true,
    );
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.introSeen, isTrue);
  });

  test('T16 seçim yazılır ve sonraki açılışta okunur (FR-54, AC-22)', () async {
    final storage = FakeSettingsStorage();
    final settings = await load(storage);
    var changes = 0;
    settings.addListener(() => changes++);
    for (final mode in ThemeMode.values) {
      expect(await settings.setThemeMode(mode), isTrue);
      expect((await load(storage)).themeMode, mode);
    }
    expect(changes, ThemeMode.values.length);
  });

  test('T16 yazılamazsa false döner, tema bu oturumda uygulanır '
      '(FR-54)', () async {
    final storage = FakeSettingsStorage()..failsToWrite = true;
    final settings = await load(storage);
    expect(await settings.setThemeMode(ThemeMode.dark), isFalse);
    expect(settings.themeMode, ThemeMode.dark);
    expect((await load(storage)).themeMode, ThemeMode.system);
  });
}
