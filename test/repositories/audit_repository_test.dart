import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/audit_entry.dart';
import 'package:itops_mobile/repositories/audit_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_audit.dart';

void main() {
  late FakeHttpAdapter adapter;

  AuditRepository repo(Object? body) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, 200));
    return AuditRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    );
  }

  test('T10 boş kişi, boş kayıt numarası, bilinmeyen işlem (FR-60)', () {
    final entry = AuditEntry.fromJson(
      auditEntryJson(action: 'ARCHIVE', actor: null, entityId: null),
    );
    expect(entry.action, isNull);
    expect(entry.actionName, 'ARCHIVE');
    expect((entry.actorName, entry.entityId), (null, null));
    expect((entry.oldValues, entry.newValues), (null, null));
  });

  test('T11 süzgeçler backend parametresi olur (FR-60, NFR-09)', () async {
    await repo(pageJson(auditJson())).fetchPage(
      page: 2,
      action: AuditAction.roleChange,
      entityType: 'users',
      from: DateTime(2026, 12),
      to: DateTime(2026, 12, 28),
    );
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/v1/audit-logs');
    expect(request.uri.queryParameters, {
      'page': '2',
      'size': '20',
      'action': 'ROLE_CHANGE',
      'entityType': 'users',
      'from': '2026-12-01',
      'to': '2026-12-28',
    });
  });

  test('T11 süzgeçsiz istek yalnızca sayfayı gönderir (FR-60)', () async {
    final page = await repo(pageJson(auditJson())).fetchPage();
    expect(page.content, hasLength(4));
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '0',
      'size': '20',
    });
  });

  test('T11 kayıt türleri; okunamayan cevap server hatası (FR-60)', () async {
    expect(await repo(['assets', 'users']).fetchEntityTypes(), [
      'assets',
      'users',
    ]);
    expect(adapter.requests.single.uri.path, '/api/v1/audit-logs/entity-types');
    for (final body in <Object?>[
      null,
      {'x': 1},
      [1],
    ]) {
      await expectLater(
        repo(body).fetchEntityTypes(),
        throwsA(isA<AppException>()),
      );
    }
  });
}
