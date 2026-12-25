import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/repositories/notification_repository.dart';
import 'package:itops_mobile/repositories/report_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_summaries.dart';

void main() {
  late FakeHttpAdapter adapter;

  ApiClient api(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return ApiClient(
      config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
      tokenStorage: InMemoryTokenStorage('t'),
      httpClientAdapter: adapter,
    );
  }

  void expectGet(String path) {
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'https://x/api/v1/$path');
    expect(request.headers['Authorization'], 'Bearer t');
  }

  Matcher throwsType(AppErrorType type) =>
      throwsA(isA<AppException>().having((e) => e.type, 'type', type));

  test('T02 kendi özeti /reports/me ucundan gelir (FR-10)', () async {
    final summary = await ReportRepository(api(mySummaryJson()))
        .fetchMySummary();
    expectGet('reports/me');
    expect(summary.totalTickets, 5);
  });

  test('T02 kurum özeti summary nesnesinden okunur, dıştaki openTickets '
      'listesiyle karışmaz (FR-11)', () async {
    final summary = await ReportRepository(
      api({
        'summary': orgSummaryJson(),
        'openTickets': [
          {'ticketId': 1},
        ],
      }),
    ).fetchOrgSummary();
    expectGet('reports/overview');
    expect(summary.openTickets, 24);
  });

  test('T02 okunmamış sayısı (FR-42)', () async {
    final count = await NotificationRepository(api({'unread': 3}))
        .fetchUnreadCount();
    expectGet('notifications/unread-count');
    expect(count, 3);
  });

  test('T02 beklenmeyen veya eksik cevap server hatası olur (NFR-04)', () {
    final incomplete = orgSummaryJson()..remove('faultyAssets');
    for (final body in <Object?>[
      null,
      <Object?>[],
      {'x': 1},
    ]) {
      final reports = ReportRepository(api(body));
      expect(reports.fetchMySummary(), throwsType(AppErrorType.server));
      expect(reports.fetchOrgSummary(), throwsType(AppErrorType.server));
      expect(
        NotificationRepository(api(body)).fetchUnreadCount(),
        throwsType(AppErrorType.server),
      );
    }
    expect(
      ReportRepository(api({'summary': incomplete})).fetchOrgSummary(),
      throwsType(AppErrorType.server),
    );
  });

  test('T02 403 yetki hatası olarak döner (FR-11)', () {
    expect(
      ReportRepository(
        api({'status': 403, 'message': 'Bu işlem için yetkiniz yok'}, 403),
      ).fetchOrgSummary(),
      throwsType(AppErrorType.forbidden),
    );
  });
}
