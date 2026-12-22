import 'package:flutter/foundation.dart';

/// Uygulama ayarları (docs/03 "API istemcisi").
///
/// API adresi kodda yazmaz; çalıştırırken verilir:
///   flutter run --dart-define-from-file=config/cloud.json   (Render)
///   flutter run --dart-define-from-file=config/local.json   (emülatörden yerel backend)
class AppConfig {
  const AppConfig({required this.apiBaseUrl, required this.isRelease});

  /// `--dart-define` ile verilen değerleri okur.
  factory AppConfig.fromEnvironment() => const AppConfig(
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    isRelease: kReleaseMode,
  );

  /// Sunucunun kök adresi, örnek `https://mobil-itops-manager.onrender.com`.
  final String apiBaseUrl;

  /// Yayın (release) sürümü mü? Yayında yalnızca HTTPS kabul edilir (NFR-06).
  final bool isRelease;

  /// Adres kullanılabilir mi? Boşsa, geçersizse veya yayında `https://` değilse hayır.
  bool get isConfigured {
    final uri = Uri.tryParse(apiBaseUrl.trim());
    if (uri == null || uri.host.isEmpty) return false;
    if (uri.scheme == 'https') return true;
    return uri.scheme == 'http' && !isRelease;
  }

  /// Sondaki `/` atılmış adres.
  String get normalizedBaseUrl {
    var url = apiBaseUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }
}
