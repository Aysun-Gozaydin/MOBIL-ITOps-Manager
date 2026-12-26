import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Uygulamanın kimliği ve gömülü kaynakların lisansı (FR-70).
abstract final class AppInfo {
  static const String name = 'ITOps Mobile';

  /// `pubspec.yaml` ile aynı olmalı; testi vardır.
  static const String version = '1.0.0';

  static const String developer = 'Aysun Gözaydın';
  static const String course = 'Mobil Yazılım Geliştirme dönem projesi';

  static const String fontLicenseAsset = 'assets/fonts/OFL.txt';

  /// Inter'in lisansını Flutter'ın lisans sayfasına ekler.
  static void registerLicenses() => LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(fontLicenseAsset);
    yield LicenseEntryWithLineBreaks(const ['Inter'], text);
  });
}
