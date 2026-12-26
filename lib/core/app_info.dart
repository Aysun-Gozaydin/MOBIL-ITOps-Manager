import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Uygulamanın kimliği ve gömülü kaynakların lisansı (FR-70).
abstract final class AppInfo {
  static const String name = 'ITOps Mobile';

  /// `pubspec.yaml` ile aynı olmalı; testi vardır.
  static const String version = '1.0.0';

  static const String developer = 'Aysun Gözaydın';
  static const String course = 'Mobil Yazılım Geliştirme dönem projesi';

  static const String purpose =
      'Bir kurumun bilgisayar, yazıcı ve ağ cihazlarını, bunların kimde '
      'olduğunu ve destek taleplerini telefondan yönetmek için geliştirildi.';

  static const String fontLicenseAsset = 'assets/fonts/OFL.txt';
  static const String iconLicenseAsset =
      'assets/fonts/MaterialSymbols-LICENSE.txt';

  /// Apache 2.0, dosyanın değiştirildiğinin belirtilmesini ister.
  static const String iconNotice =
      'Material Symbols Rounded, Google. Uygulamada kullanılan ikonlar '
      'ayrılarak küçültülmüş, değiştirilmiş bir sürümdür '
      '(tool/build_icon_font.sh).';

  /// Yazı tipi ve ikonların lisansını Flutter'ın lisans sayfasına ekler.
  static void registerLicenses() => LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(fontLicenseAsset);
    yield LicenseEntryWithLineBreaks(const ['Inter'], text);
    final icons = await rootBundle.loadString(iconLicenseAsset);
    yield LicenseEntryWithLineBreaks(const [
      'Material Symbols',
    ], '$iconNotice\n\n$icons');
  });
}
