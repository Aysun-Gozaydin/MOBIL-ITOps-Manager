import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_motion.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/app_notification.dart';
import 'package:itops_mobile/models/page_result.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/providers/notification_badge_provider.dart';
import 'package:itops_mobile/providers/notification_list_provider.dart';
import 'package:itops_mobile/repositories/notification_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_notifications.dart';

/// Kayıtları gerçekten silen ve sayfalayan sahte sunucu.
class _Server extends NotificationRepository {
  _Server(int count)
    : rows = [
        for (var id = count; id > 0; id--)
          AppNotification.fromJson(notificationJson(id: id)),
      ],
      super(
        ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
          tokenStorage: InMemoryTokenStorage(),
        ),
      );

  List<AppNotification> rows;
  final List<int> deletes = [];
  int unreadRequests = 0;
  AppException? deleteError;

  /// Verilirse silme bunu bekler.
  Completer<void>? deleteGate;

  @override
  Future<PageResult<AppNotification>> fetchNotifications({
    int page = 0,
    bool unreadOnly = false,
  }) async {
    final all = [
      for (final row in rows)
        if (!unreadOnly || !row.isRead) row,
    ];
    return PageResult(
      content: all.skip(page * 20).take(20).toList(),
      page: page,
      size: 20,
      totalElements: all.length,
      totalPages: (all.length / 20).ceil(),
    );
  }

  @override
  Future<int> fetchUnreadCount() async {
    unreadRequests++;
    return rows.where((r) => !r.isRead).length;
  }

  @override
  Future<int> markRead(int id) async {
    rows = [for (final r in rows) r.id == id ? r.asRead() : r];
    return rows.where((r) => !r.isRead).length;
  }

  @override
  Future<void> delete(int id) async {
    deletes.add(id);
    await deleteGate?.future;
    if (deleteError != null) throw deleteError!;
    rows = [
      for (final r in rows)
        if (r.id != id) r,
    ];
  }
}

void main() {
  late _Server server;
  late NotificationBadgeProvider badge;
  late NotificationListProvider list;
  late List<AppException> failures;

  Future<void> open(int count) async {
    server = _Server(count);
    final auth = AuthProvider(
      repository: FakeAuthRepository(),
      tokenStorage: InMemoryTokenStorage(),
    );
    badge = NotificationBadgeProvider(repository: server, auth: auth);
    await auth.login(email: 'a@b.c', password: 'x');
    failures = [];
    list = NotificationListProvider(
      repository: server,
      badge: badge,
      onDeleteFailed: failures.add,
    );
    await list.load();
  }

  List<int> ids() => [for (final item in list.items) item.id];
  AppNotification item(int id) => list.items.firstWhere((i) => i.id == id);

  /// Süreyi beklemeden ilerletir; asıl kod `Timer` kullanır.
  void timed(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        await body(tester);
        // Bekleyen sayaç kalmasın.
        list.dispose();
      });

  timed('T05 satır hemen kalkar, istek süre dolunca bir kez gider (FR-44)', (
    tester,
  ) async {
    await open(3);
    final counts = server.unreadRequests;
    list.delete(item(2));
    expect(ids(), [3, 1]);
    expect(list.total, 2);
    await tester.pump(AppMotion.undoWindow - const Duration(milliseconds: 1));
    expect(server.deletes, isEmpty);
    expect(server.unreadRequests, counts, reason: 'rozet bekler');
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(AppMotion.undoWindow);
    expect(server.deletes, [2]);
    expect(server.unreadRequests, counts + 1);
    expect(badge.unread, 2);
  });

  timed('T05 "Geri al": istek hiç gitmez, satır aynı yerine ve aynı okunma '
      'durumuyla döner (FR-44)', (tester) async {
    await open(3);
    await list.markRead(item(2));
    list.delete(item(2));
    list.undoDelete();
    expect(ids(), [3, 2, 1]);
    expect(list.total, 3);
    expect(item(2).isRead, isTrue);
    await tester.pump(AppMotion.undoWindow * 2);
    await list.commitPendingDelete();
    expect(server.deletes, isEmpty);
  });

  timed('T05 ikinci silme ilkini hemen gönderir; "Geri al" sonuncusunu '
      'getirir (FR-44)', (tester) async {
    await open(3);
    list.delete(item(3));
    list.delete(item(2));
    expect(server.deletes, [3]);
    list.undoDelete();
    await tester.pump(AppMotion.undoWindow);
    expect(ids(), [2, 1]);
    expect(server.deletes, [3]);
  });

  timed('T05 beklerken ve istek yoldayken yenilenen listede satır görünmez, '
      'toplamda sayılmaz (FR-44)', (tester) async {
    await open(3);
    list.delete(item(2));
    await list.refresh();
    expect(ids(), [3, 1]);
    expect(list.total, 2);

    server.deleteGate = Completer();
    unawaited(list.commitPendingDelete());
    await list.refresh();
    expect(ids(), [3, 1]);
    expect(list.total, 2);
    server.deleteGate!.complete();
    await tester.pump();
    await list.refresh();
    expect(ids(), [3, 1]);
    expect(list.total, 2);
  });

  timed('T05 hatada satır yerine döner ve haber verilir (FR-44)', (
    tester,
  ) async {
    await open(3);
    server.deleteError = const AppException.network();
    list.delete(item(2));
    await tester.pump(AppMotion.undoWindow);
    await tester.pump();
    expect(ids(), [3, 2, 1]);
    expect(list.total, 3);
    expect(failures.single.type, AppErrorType.network);
    // Yeniden denenebilir.
    server.deleteError = null;
    list.delete(item(2));
    await list.commitPendingDelete();
    expect(server.rows.map((r) => r.id), [3, 1]);
  });

  testWidgets('T05 çıkışta bekleyen silme gitmez, bildirim durur (FR-44)', (
    tester,
  ) async {
    await open(3);
    list.delete(item(2));
    list.dispose();
    await tester.pump(AppMotion.undoWindow * 2);
    expect(server.deletes, isEmpty);
    expect(server.rows, hasLength(3));
  });

  timed('T05 son bildirim silinince boş durum, geri alınınca liste '
      '(FR-44, NFR-01)', (tester) async {
    await open(1);
    list.delete(item(1));
    expect(list.status, ViewStatus.empty);
    list.undoDelete();
    expect(list.status, ViewStatus.data);
  });

  Future<List<int>> loadAll() async {
    while (list.hasMore) {
      await list.loadMore();
    }
    return ids();
  }

  List<int> down(int from, {Set<int> except = const {}}) => [
    for (var id = from; id > 0; id--)
      if (!except.contains(id)) id,
  ];

  timed('T06 silmeden sonra hiçbir bildirim atlanmaz (FR-44, NFR-09)', (
    tester,
  ) async {
    for (final deleted in [
      {45},
      {45, 40, 30},
    ]) {
      await open(45);
      for (final id in deleted) {
        list.delete(item(id));
        await list.commitPendingDelete();
      }
      expect(await loadAll(), down(45, except: deleted));
      expect(list.total, 45 - deleted.length);
      list.dispose();
    }
    // Silme isteği beklerken de atlanmaz.
    await open(45);
    list.delete(item(44));
    expect(await loadAll(), down(45, except: {44}));
  });

  timed('T06 "Okunmamış" filtresinde okunan satırdan sonra da atlanmaz '
      '(FR-43, NFR-09)', (tester) async {
    await open(45);
    list.setUnreadOnly(true);
    await tester.pump();
    for (final id in [45, 44, 43]) {
      expect(await list.markRead(item(id)), isNull);
    }
    expect(list.total, 42);
    expect(await loadAll(), down(45));
  });

  timed('T06 araya yeni bildirimler girerse liste yine sona ulaşır '
      '(NFR-09)', (tester) async {
    await open(45);
    server.rows = [
      for (var id = 85; id > 45; id--)
        AppNotification.fromJson(notificationJson(id: id)),
      ...server.rows,
    ];
    final loaded = await loadAll();
    expect(loaded, containsAll(down(45)));
    expect(loaded.toSet(), hasLength(loaded.length), reason: 'tekrar yok');
  });
}
