import 'package:integration_test/integration_test_driver.dart';

/// `flutter drive` için sürücü; sonuç dosyası yazılmaz.
Future<void> main() => integrationDriver(responseDataCallback: null);
