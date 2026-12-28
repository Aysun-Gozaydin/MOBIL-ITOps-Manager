import '../../integration_test/scenario_test.dart' as scenario;
import 'local_binding.dart';

/// Emülatörsüz prova: `tool/integration_test.sh` yerel sunucuyla çalıştırır.
Future<void> main() async {
  await prepareLocalRun();
  scenario.main();
}
