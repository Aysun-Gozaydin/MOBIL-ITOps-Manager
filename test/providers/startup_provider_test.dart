import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/providers/startup_provider.dart';

import '../fakes/fake_health_repository.dart';

/// docs/03 "Sunucunun uyanması": gerçek süreler 5 sn / 120 sn; testte kısaltılır.
void main() {
  late FakeHealthRepository repository;

  StartupProvider provider({
    bool configured = true,
    Future<void> Function()? restoreSession,
  }) => StartupProvider(
    repository: repository,
    isConfigured: configured,
    restoreSession: restoreSession ?? () async {},
    wakeNoticeAfter: const Duration(milliseconds: 50),
    timeout: const Duration(milliseconds: 300),
  );

  setUp(() => repository = FakeHealthRepository());

  test('adres ayarlı değilse istek atılmaz: notConfigured (FR-67)', () async {
    final p = provider(configured: false);
    await p.check();
    expect(p.status, StartupStatus.notConfigured);
    expect(repository.calls, 0);
  });

  test('checking → waking → ready (FR-67)', () async {
    final p = provider();
    final done = p.check();
    expect(p.status, StartupStatus.checking);

    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(p.status, StartupStatus.waking);

    repository.completer.complete(sampleHealth);
    await done;
    expect(p.status, StartupStatus.ready);
    p.dispose();
  });

  test(
    'hızlı cevapta beklemeden geçer, uyanma mesajı çıkmaz (FR-67)',
    () async {
      final p = provider();
      final done = p.check();
      repository.completer.complete(sampleHealth);
      await done;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(p.status, StartupStatus.ready);
      p.dispose();
    },
  );

  test('süre dolunca network hatası (FR-67)', () async {
    final p = provider();
    await p.check(); // cevap hiç gelmez
    expect(p.status, StartupStatus.error);
    expect(p.error?.type, AppErrorType.network);
    p.dispose();
  });

  test(
    'sunucu hatası error durumuna geçer; Tekrar dene yeni istek atar (FR-67)',
    () async {
      final p = provider();
      final first = p.check();
      repository.completer.completeError(const AppException.server());
      await first;
      expect(p.status, StartupStatus.error);
      expect(p.error?.type, AppErrorType.server);

      final second = p.check();
      expect(repository.calls, 2);
      expect(p.status, StartupStatus.checking);
      repository.completer.complete(sampleHealth);
      await second;
      expect(p.status, StartupStatus.ready);
      p.dispose();
    },
  );

  test('sunucu hazır olmadan oturum sınanmaz (FR-06)', () async {
    var restoreCalls = 0;
    final p = provider(restoreSession: () async => restoreCalls++);
    final done = p.check();
    expect(restoreCalls, 0);
    repository.completer.complete(sampleHealth);
    await done;
    expect(restoreCalls, 1);
    p.dispose();
  });

  test(
    'oturum sınanırken ağ hatası: error, Tekrar dene mümkün (FR-06)',
    () async {
      final p = provider(
        restoreSession: () async => throw const AppException.network(),
      );
      final done = p.check();
      repository.completer.complete(sampleHealth);
      await done;
      expect(p.status, StartupStatus.error);
      expect(p.error?.type, AppErrorType.network);
      p.dispose();
    },
  );
}
