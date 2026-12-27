import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/providers/notification_badge_provider.dart';
import 'package:itops_mobile/repositories/notification_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_user.dart';

/// Her istek bir [Completer] açar; cevabın sırasını test belirler.
class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository()
    : super(
        ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
          tokenStorage: InMemoryTokenStorage(),
        ),
      );

  final List<Completer<int>> requests = [];

  @override
  Future<int> fetchUnreadCount() {
    requests.add(Completer<int>());
    return requests.last.future;
  }
}

void main() {
  late FakeAuthRepository authRepo;
  late AuthProvider auth;
  late _FakeNotificationRepository repo;
  late NotificationBadgeProvider badge;

  setUp(() {
    authRepo = FakeAuthRepository();
    auth = AuthProvider(
      repository: authRepo,
      tokenStorage: InMemoryTokenStorage(),
    );
    repo = _FakeNotificationRepository();
    badge = NotificationBadgeProvider(repository: repo, auth: auth);
  });

  Future<void> login() => auth.login(email: 'a@b.c', password: 'x');

  Future<void> answer(int index, int count) async {
    repo.requests[index].complete(count);
    await pumpEventQueue();
  }

  test('T10 oturum açılınca sayı alınır, çıkışta sıfırlanır (FR-42)', () async {
    await badge.refresh();
    expect(repo.requests, isEmpty, reason: 'oturum yokken istek atılmaz');
    await login();
    await answer(0, 3);
    expect(badge.unread, 3);
    await auth.logout();
    expect(badge.unread, 0);
  });

  test('T10 hata sessizdir, son sayı kalır (FR-42)', () async {
    await login();
    await answer(0, 3);
    final refresh = badge.refresh();
    repo.requests[1].completeError(const AppException.network());
    await refresh;
    expect(badge.unread, 3);
  });

  test('T10 önceki oturumdan geç gelen cevap yok sayılır (FR-42)', () async {
    await login();
    await auth.logout();
    await login();
    await answer(0, 9);
    expect(badge.unread, 0);
    await answer(1, 2);
    expect(badge.unread, 2);
  });

  test('T10 geç gelen eski cevap yeni sayının yerine geçmez (FR-42)', () async {
    await login();
    unawaited(badge.refresh());
    await answer(1, 1);
    await answer(0, 9);
    expect(badge.unread, 1);
  });

  test('T10 parola zorunluyken istek atılmaz, sonra alınır (FR-04)', () async {
    authRepo.onFetchMe = () async => sampleUser(mustChangePassword: true);
    await login();
    expect(repo.requests, isEmpty);
    await auth.changePassword(currentPassword: 'a', newPassword: 'b');
    expect(repo.requests, hasLength(1));
  });

  test('T07 okundu cevabındaki sayı yazılır, ek istek gitmez; süren eski '
      'istek onu ezmez (FR-42, FR-43)', () async {
    await login();
    await badge.follow(() async => 2);
    expect(badge.unread, 2);
    expect(repo.requests, hasLength(1));
    await answer(0, 9);
    expect(badge.unread, 2);
    await badge.follow(() async => 0);
    expect(badge.unread, 0);
  });

  test('T07 okundu isteğinin hatası çağırana döner, sayı kalır '
      '(FR-42)', () async {
    await login();
    await answer(0, 3);
    await expectLater(
      badge.follow(() async => throw const AppException.network()),
      throwsA(isA<AppException>()),
    );
    expect(badge.unread, 3);
  });

  test('sekmeye girince liste ve sayı birlikte yenilenir (FR-42)', () async {
    await login();
    var reloads = 0;
    badge.reloads.addListener(() => reloads++);
    badge.refreshAll();
    expect((reloads, repo.requests.length), (1, 2));
  });

  test('kapandıktan sonra gelen cevap hata vermez', () async {
    await login();
    badge.dispose();
    await answer(0, 5);
  });
}
