import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/main.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/services/api_client.dart';

import 'fake_auth_repository.dart';
import 'fake_http_adapter.dart';
import 'in_memory_token_storage.dart';

/// Uygulamanın tamamını sahte sunucuyla açar: açılış kontrolü ve router gerçek kodla çalışır.
class AppHarness {
  AppHarness({String? token}) : storage = InMemoryTokenStorage(token);

  final InMemoryTokenStorage storage;
  final repo = FakeAuthRepository();
  late final AuthProvider auth;

  Future<void> pump(WidgetTester tester) async {
    const config = AppConfig(apiBaseUrl: 'https://x', isRelease: false);
    final api = ApiClient(
      config: config,
      tokenStorage: storage,
      httpClientAdapter: FakeHttpAdapter(
        (_) async => jsonResponse({
          'status': 'UP',
          'database': 'test',
          'serverVersion': '18',
          'departmentCount': 1,
          'employeeCount': 1,
          'assetCategoryCount': 1,
        }, 200),
      ),
    );
    auth = AuthProvider(repository: repo, tokenStorage: storage)..attachTo(api);
    await tester.pumpWidget(
      ItOpsApp(
        config: config,
        apiClient: api,
        authRepository: repo,
        authProvider: auth,
      ),
    );
    await tester.pumpAndSettle();
  }
}
