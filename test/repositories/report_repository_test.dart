import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/repositories/report_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_reports.dart';

/// T16: dört rapor ucu (FR-46, FR-47).
void main() {
  final calls =
      <
        String,
        (Map<String, dynamic>, Future<Object> Function(ReportRepository))
      >{
        'inventory': (inventoryReportJson(), (r) => r.fetchInventory()),
        'tickets': (ticketReportJson(), (r) => r.fetchTickets()),
        'maintenance': (maintenanceReportJson(), (r) => r.fetchMaintenance()),
        'costs': (costReportJson(), (r) => r.fetchCosts()),
      };

  for (final MapEntry(key: path, value: (body, call)) in calls.entries) {
    (FakeHttpAdapter, ReportRepository) server(Object? body, [int code = 200]) {
      final adapter = FakeHttpAdapter((_) async => jsonResponse(body, code));
      final api = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      );
      return (adapter, ReportRepository(api));
    }

    Matcher throwsType(AppErrorType type) =>
        throwsA(isA<AppException>().having((e) => e.type, 'type', type));

    test('T16 GET /reports/$path (FR-46, FR-47)', () async {
      final (adapter, repository) = server(body);
      await call(repository);
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'https://x/api/v1/reports/$path');
    });

    test('T16 /reports/$path: 403 yetki, bozuk cevap sunucu hatası olur '
        '(NFR-04)', () async {
      await expectLater(
        call(server({'message': 'x'}, 403).$2),
        throwsType(AppErrorType.forbidden),
      );
      await expectLater(
        call(server(<String, dynamic>{}).$2),
        throwsType(AppErrorType.server),
      );
    });
  }
}
