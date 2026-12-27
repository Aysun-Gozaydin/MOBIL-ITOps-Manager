import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/repositories/notification_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_notifications.dart';

void main() {
  late FakeHttpAdapter adapter;

  NotificationRepository repo(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return NotificationRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    );
  }

  void expectSent(String method, String path) {
    final request = adapter.requests.single;
    expect((request.method, request.uri.path), (method, '/api/v1/$path'));
    expect(request.data, isNull);
  }

  test('T04 liste: sayfa ve "Okunmamış" filtresi (FR-41)', () async {
    final page = pageJson([notificationJson()], total: 25, totalPages: 2);
    final result = await repo(page).fetchNotifications();
    expect((result.totalElements, result.hasNext), (25, true));
    expectSent('GET', 'notifications');
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '0',
      'size': '20',
    });

    await repo(page).fetchNotifications(page: 1, unreadOnly: true);
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '1',
      'size': '20',
      'unread': 'true',
    });
  });

  test('T04 okundu yapma kalan sayıyı döner (FR-42, FR-43)', () async {
    expect(await repo({'unread': 4}).fetchUnreadCount(), 4);
    expectSent('GET', 'notifications/unread-count');
    expect(await repo({'unread': 3}).markRead(9), 3);
    expectSent('PATCH', 'notifications/9/read');
    expect(await repo({'unread': 0}).markAllRead(), 0);
    expectSent('POST', 'notifications/read-all');
  });

  test('T04 silme: 204 ve 404 başarıdır, diğer hatalar fırlatılır '
      '(FR-44)', () async {
    await repo(null, 204).delete(9);
    expectSent('DELETE', 'notifications/9');
    await repo({'message': 'Bildirim bulunamadı: 9'}, 404).delete(9);
    await expectLater(
      repo({'message': 'x'}, 500).delete(9),
      throwsA(isA<AppException>()),
    );
  });

  test('T04 beklenmeyen cevap sunucu hatasıdır (NFR-04)', () async {
    await expectLater(
      repo({'sayi': 1}).markRead(1),
      throwsA(
        isA<AppException>().having((e) => e.type, 'tür', AppErrorType.server),
      ),
    );
  });
}
