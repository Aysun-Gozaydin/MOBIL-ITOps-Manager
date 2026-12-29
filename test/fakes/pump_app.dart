import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/main.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/providers/settings_provider.dart';
import 'package:itops_mobile/services/api_client.dart';

import 'fake_auth_repository.dart';
import 'fake_code_reader.dart';
import 'fake_http_adapter.dart';
import 'fake_settings_storage.dart';
import 'in_memory_token_storage.dart';
import 'memory_list_storage.dart';
import 'sample_assets.dart';
import 'sample_assignments.dart';
import 'sample_audit.dart';
import 'sample_catalog.dart';
import 'sample_maintenance.dart';
import 'sample_notifications.dart';
import 'sample_reports.dart';
import 'sample_summaries.dart';
import 'sample_tickets.dart';
import 'sample_user.dart';

/// Uygulamanın tamamını sahte sunucuyla açar: açılış kontrolü ve router gerçek kodla çalışır.
class AppHarness {
  /// Tanıtım varsayılan olarak görülmüş sayılır; ilk açılışı [introSeen] ile deneyin.
  /// [listStorage] verilirse önceki açılışta saklanan listeler durur.
  AppHarness({
    String? token,
    bool introSeen = true,
    MemoryListStorage? listStorage,
  }) : storage = InMemoryTokenStorage(token),
       listStorage = listStorage ?? MemoryListStorage(),
       settingsStorage = FakeSettingsStorage(introSeen: introSeen);

  final InMemoryTokenStorage storage;
  final FakeSettingsStorage settingsStorage;
  final MemoryListStorage listStorage;

  /// Ana sayfanın gördüğü saat.
  DateTime now = DateTime(2026, 12, 26, 10);
  final repo = FakeAuthRepository();
  late final AuthProvider auth;

  /// Auth dışındaki uçların cevapları (`/api` sonrası yol); test değiştirebilir.
  final Map<String, Future<ResponseBody> Function()> responses = {
    '/health': () async => jsonResponse({
      'status': 'UP',
      'database': 'test',
      'serverVersion': '18',
      'departmentCount': 1,
      'employeeCount': 1,
      'assetCategoryCount': 1,
    }, 200),
    '/v1/reports/me': () async => jsonResponse(mySummaryJson(), 200),
    '/v1/reports/overview': () async => jsonResponse(overviewJson(), 200),
    '/v1/reports/inventory': () async =>
        jsonResponse(inventoryReportJson(), 200),
    '/v1/reports/tickets': () async => jsonResponse(ticketReportJson(), 200),
    '/v1/reports/maintenance': () async =>
        jsonResponse(maintenanceReportJson(), 200),
    '/v1/reports/costs': () async => jsonResponse(costReportJson(), 200),
    '/v1/notifications/unread-count': () async =>
        jsonResponse({'unread': 0}, 200),
    '/v1/notifications': () async =>
        jsonResponse(pageJson([notificationJson()]), 200),
    '/v1/assets': () async =>
        jsonResponse(pageJson([assetListItemJson()]), 200),
    '/v1/assets/my': () async => jsonResponse([assetListItemJson()], 200),
    '/v1/assets/1': () async => jsonResponse(assetDetailJson(), 200),
    '/v1/assets/1/timeline': () async => jsonResponse([
      assetEventJson('LOCATION', subject: 'A Blok / 2 / 201'),
      assetEventJson('CREATED', subject: 'Deneme Tedarik', actor: null),
    ], 200),
    '/v1/tickets': () async => jsonResponse(pageJson([ticketItemJson()]), 200),
    '/v1/tickets/12': () async => jsonResponse(ticketDetailJson(), 200),
    '/v1/tickets/workload': () async => jsonResponse(workloadJson(), 200),
    '/v1/assignments': () async =>
        jsonResponse(pageJson([assignmentJson()]), 200),
    '/v1/assignments/my': () async => jsonResponse([assignmentJson()], 200),
    '/v1/assignments/7': () async => jsonResponse(assignmentJson(), 200),
    '/v1/maintenance': () async =>
        jsonResponse(pageJson([maintenanceJson()]), 200),
    '/v1/maintenance/5': () async => jsonResponse(maintenanceDetailJson(), 200),
    '/v1/assets/1/assignments': () async =>
        jsonResponse([assignmentJson()], 200),
    '/v1/employees': () async => jsonResponse([employeeJson()], 200),
    '/v1/employees/34': () async => jsonResponse(employeeJson(), 200),
    '/v1/users': () async => jsonResponse(accountsJson(), 200),
    '/v1/audit-logs': () async =>
        jsonResponse(pageJson(auditJson(), total: 4), 200),
    '/v1/audit-logs/entity-types': () async =>
        jsonResponse(['asset_categories', 'assets', 'users'], 200),
    '/v1/departments': () async => jsonResponse([
      {'departmentId': 2, 'name': 'Muhasebe', 'active': true},
    ], 200),
    '/v1/asset-categories': () async => jsonResponse([
      categoryJson(name: 'Dizüstü Bilgisayar'),
      categoryJson(id: 4, name: 'Monitör', type: 'MONITOR'),
    ], 200),
  };

  /// Sahte sunucuya giden istekler, sırasıyla.
  final List<String> requests = [];

  /// Aynı isteklerin tamamı: metot, parametre ve gövde kontrolü için.
  final List<RequestOptions> sent = [];

  RequestOptions lastTo(String path) => sent.lastWhere((r) => r.path == path);

  int requestCount(String path) => requests.where((r) => r == path).length;

  /// [settle] false ise bitmeyen isteklerde beklenmez, yalnızca birkaç kare çizilir.
  Future<void> pump(WidgetTester tester, {bool settle = true}) async {
    const config = AppConfig(apiBaseUrl: 'https://x', isRelease: false);
    final api = ApiClient(
      config: config,
      tokenStorage: storage,
      httpClientAdapter: FakeHttpAdapter((options) {
        requests.add(options.path);
        sent.add(options);
        return responses[options.path]!();
      }),
    );
    auth = AuthProvider(repository: repo, tokenStorage: storage)..attachTo(api);
    await initializeFormatters();
    final settings = SettingsProvider(settingsStorage);
    await settings.load();
    await tester.pumpWidget(
      ItOpsApp(
        config: config,
        apiClient: api,
        authRepository: repo,
        authProvider: auth,
        settings: settings,
        listStorage: listStorage,
        clock: () => now,
        codeReader: ({required onCode}) => FakeCodeReader(onCode: onCode),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
      return;
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}
