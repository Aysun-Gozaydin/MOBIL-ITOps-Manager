import 'dart:async';

import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/models/health_info.dart';
import 'package:itops_mobile/repositories/health_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import 'in_memory_token_storage.dart';

/// Cevabı testin kontrol ettiği sahte sağlık deposu: [completer] tamamlanana kadar cevap gelmez.
class FakeHealthRepository extends HealthRepository {
  FakeHealthRepository()
    : super(
        ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
          tokenStorage: InMemoryTokenStorage(),
        ),
      );

  Completer<HealthInfo> completer = Completer<HealthInfo>();
  int calls = 0;

  @override
  Future<HealthInfo> fetchHealth({
    Duration receiveTimeout = HealthRepository.wakeTimeout,
  }) {
    calls++;
    completer = Completer<HealthInfo>();
    return completer.future;
  }
}

const sampleHealth = HealthInfo(
  status: 'UP',
  database: 'neondb',
  serverVersion: '18.7 (fc890652)',
  departmentCount: 10,
  employeeCount: 60,
  assetCategoryCount: 7,
);
