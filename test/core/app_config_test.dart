import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';

void main() {
  AppConfig config(String url, {bool release = false}) =>
      AppConfig(apiBaseUrl: url, isRelease: release);

  test('HTTPS adres her sürümde geçerli', () {
    expect(
      config('https://mobil-itops-manager.onrender.com').isConfigured,
      isTrue,
    );
    expect(
      config(
        'https://mobil-itops-manager.onrender.com',
        release: true,
      ).isConfigured,
      isTrue,
    );
  });

  test('HTTP yalnızca geliştirme sürümünde kabul edilir (NFR-06)', () {
    expect(config('http://10.0.2.2:8080').isConfigured, isTrue);
    expect(config('http://10.0.2.2:8080', release: true).isConfigured, isFalse);
  });

  test('boş veya geçersiz adres ayarsız sayılır', () {
    expect(config('').isConfigured, isFalse);
    expect(config('   ').isConfigured, isFalse);
    expect(config('mobil-itops-manager.onrender.com').isConfigured, isFalse);
    expect(config('ftp://ornek.com').isConfigured, isFalse);
  });

  test('sondaki / atılır', () {
    expect(config('https://ornek.com/').normalizedBaseUrl, 'https://ornek.com');
    expect(
      config(' https://ornek.com// ').normalizedBaseUrl,
      'https://ornek.com',
    );
  });
}
