import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_info.dart';
import 'package:itops_mobile/core/app_theme.dart';

// Uygulama ikonu ve açılış (docs/prompts/release/final-release.md, C1). Dosyaları tool/build_app_icon.py üretir.
void main() {
  const res = 'android/app/src/main/res';
  String read(String path) => File('$res/$path').readAsStringSync();

  test('uygulamanın telefondaki adı ve ikonları tanımlı', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="${AppInfo.name}"'));
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
  });

  test('uyarlanabilir ikonun zemini, ön yüzü ve tek renkli hali var', () {
    final icon = read('mipmap-anydpi-v26/ic_launcher.xml');
    for (final (layer, drawable) in [
      ('background', '@color/launch_indigo'),
      ('foreground', '@drawable/ic_launcher_foreground'),
      ('monochrome', '@drawable/ic_launcher_foreground'),
    ]) {
      expect(icon, contains('<$layer android:drawable="$drawable"'));
    }
    expect(read('drawable/ic_launcher_foreground.xml'), contains('<vector'));
  });

  test('eski sürümler için beş boyda PNG var', () {
    for (final (folder, size) in [
      ('mdpi', 48),
      ('hdpi', 72),
      ('xhdpi', 96),
      ('xxhdpi', 144),
      ('xxxhdpi', 192),
    ]) {
      final bytes = File('$res/mipmap-$folder/ic_launcher.png')
          .readAsBytesSync();
      final header = ByteData.sublistView(bytes, 16, 24);
      expect((header.getUint32(0), header.getUint32(4)), (size, size));
    }
  });

  test('açılışta Flutter logosu yerine kendi işaretimiz, indigo zeminde', () {
    for (final folder in ['values-v31', 'values-night-v31']) {
      final style = read('$folder/styles.xml');
      expect(style, contains('windowSplashScreenAnimatedIcon'));
      expect(style, contains('@drawable/splash_mark'));
    }
    for (final folder in ['drawable', 'drawable-v21']) {
      expect(
        read('$folder/launch_background.xml'),
        contains('@drawable/splash_mark'),
      );
    }
    final indigo = AppTheme.light
        .extension<ModuleColors>()!
        .of(AppModule.general)
        .gradient
        .first
        .toARGB32()
        .toRadixString(16)
        .substring(2)
        .toUpperCase();
    expect(read('values/colors.xml'), contains('#$indigo'));
  });
}
