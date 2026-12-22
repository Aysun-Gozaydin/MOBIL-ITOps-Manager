import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/repositories/health_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';

void main() {
  HealthRepository repositoryWith(FakeHttpAdapter adapter) => HealthRepository(
    ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://ornek.onrender.com',
        isRelease: true,
      ),
      tokenStorage: InMemoryTokenStorage('token'),
      httpClientAdapter: adapter,
    ),
  );

  test('GET /api/health, tokensız ve 120 sn cevap süresiyle', () async {
    final adapter = FakeHttpAdapter(
      (_) async => jsonResponse({
        'status': 'UP',
        'database': 'neondb',
        'serverVersion': '18.7',
        'departmentCount': 1,
        'employeeCount': 2,
        'assetCategoryCount': 3,
      }, 200),
    );
    final health = await repositoryWith(adapter).fetchHealth();
    final request = adapter.requests.single;
    expect(request.uri.toString(), 'https://ornek.onrender.com/api/health');
    expect(request.headers.containsKey('Authorization'), isFalse);
    expect(request.receiveTimeout, const Duration(seconds: 120));
    expect(health.employeeCount, 2);
  });

  test('beklenmeyen gövde server hatası olur', () async {
    final adapter = FakeHttpAdapter((_) async => jsonResponse({'x': 1}, 200));
    await expectLater(
      repositoryWith(adapter).fetchHealth(),
      throwsA(
        isA<AppException>().having((e) => e.type, 'type', AppErrorType.server),
      ),
    );
  });
}
