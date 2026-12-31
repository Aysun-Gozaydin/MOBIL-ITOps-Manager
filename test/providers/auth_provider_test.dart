import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/repositories/auth_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_user.dart';

const _expired = AppException(
  AppErrorType.sessionExpired,
  AppErrorMessages.sessionExpired,
);
const _badLogin = AppException(AppErrorType.unauthorized, 'Hatalı giriş');

class _BrokenStorage extends InMemoryTokenStorage {
  bool deleted = false;

  @override
  Future<String?> read() async => throw Exception('anahtar bozuk');

  @override
  Future<void> delete() async => deleted = true;
}

void main() {
  late FakeAuthRepository repo;
  late InMemoryTokenStorage storage;
  late AuthProvider auth;

  void setUpAuth({String? token}) {
    repo = FakeAuthRepository();
    storage = InMemoryTokenStorage(token);
    auth = AuthProvider(repository: repo, tokenStorage: storage);
  }

  group('T06 açılış', () {
    test('token yok: istek atılmadan signedOut (FR-06)', () async {
      setUpAuth();
      expect(auth.status, AuthStatus.unknown);
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.sessionMessage, isNull);
      expect(repo.calls, isEmpty);
    });

    test('token geçerli: oturum devam eder (FR-06)', () async {
      setUpAuth(token: 't');
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user?.email, 'deneme@ornek.local');
      expect(storage.token, 't');
    });

    test('401: token silinir, süre doldu mesajı (FR-07)', () async {
      setUpAuth(token: 't');
      repo.onFetchMe = () async => throw _expired;
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.sessionMessage, AppErrorMessages.sessionExpired);
      expect(storage.token, isNull);
    });

    test('ağ hatası fırlatılır, token silinmez (FR-06)', () async {
      setUpAuth(token: 't');
      repo.onFetchMe = () async => throw const AppException.network();
      await expectLater(auth.restoreSession(), throwsA(isA<AppException>()));
      expect(auth.status, AuthStatus.unknown);
      expect(storage.token, 't');
    });

    test('depo okunamıyor: silinir ve signedOut (FR-06)', () async {
      final broken = _BrokenStorage();
      auth = AuthProvider(
        repository: FakeAuthRepository(),
        tokenStorage: broken,
      );
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedOut);
      expect(broken.deleted, isTrue);
    });
  });

  group('kullanıcı bilgisi (FR-53)', () {
    test('kaydetme oturumu değiştirmez, uygulayınca değişir', () async {
      setUpAuth(token: 't');
      await auth.restoreSession();
      var changes = 0;
      auth.addListener(() => changes++);
      final updated = await auth.updatePhone('0555 000 00 00');
      expect(changes, 0);
      auth.applyUser(updated);
      expect(auth.user!.phone, '0555 000 00 00');
      expect(changes, 1);
    });

    test('çıkıştan sonra gelen cevap oturumu geri açmaz', () async {
      setUpAuth(token: 't');
      await auth.restoreSession();
      final updated = await auth.updatePhone('0555 000 00 00');
      await auth.logout();
      auth.applyUser(updated);
      expect(auth.user, isNull);
      expect(auth.status, AuthStatus.signedOut);
    });
  });

  group('giriş', () {
    test('T03 başarılı: token saklanır, rol /me\'den gelir (FR-01)', () async {
      setUpAuth();
      repo.onFetchMe = () async => sampleUser(role: 'ADMIN');
      await auth.login(email: 'a', password: 'b');
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user?.role, UserRole.admin);
      expect(storage.token, 'yeni-token');
      expect(repo.calls, ['login', 'me']);
    });

    test(
      'T04 hatalı giriş: token saklanmaz, süre mesajı yok (FR-01)',
      () async {
        setUpAuth();
        await auth.restoreSession();
        repo.onLogin = () async => throw _badLogin;
        await expectLater(
          auth.login(email: 'a', password: 'b'),
          throwsA(same(_badLogin)),
        );
        expect(auth.status, AuthStatus.signedOut);
        expect(auth.sessionMessage, isNull);
        expect(storage.token, isNull);
      },
    );

    test(
      'T05 /me başarısız: token silinir, yarım oturum kalmaz (FR-01)',
      () async {
        setUpAuth();
        repo.onFetchMe = () async => throw const AppException.network();
        await expectLater(
          auth.login(email: 'a', password: 'b'),
          throwsA(isA<AppException>()),
        );
        expect(auth.status, AuthStatus.signedOut);
        expect(storage.token, isNull);
      },
    );
  });

  test(
    'T07 oturum varken 401: token silinir, mesaj gösterilir (FR-07)',
    () async {
      storage = InMemoryTokenStorage('t');
      var statusCode = 200;
      final api = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: storage,
        httpClientAdapter: FakeHttpAdapter(
          (_) async => jsonResponse(userJson(), statusCode),
        ),
      );
      auth = AuthProvider(
        repository: AuthRepository(api),
        tokenStorage: storage,
      )..attachTo(api);
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedIn);

      statusCode = 401;
      await expectLater(api.get('/v1/assets'), throwsA(isA<AppException>()));
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.user, isNull);
      expect(auth.sessionMessage, AppErrorMessages.sessionExpired);
      expect(storage.token, isNull);
    },
  );

  group('T09 çıkış', () {
    test('sunucu cevabı beklenmez (FR-08)', () async {
      setUpAuth(token: 't');
      await auth.restoreSession();
      repo.onLogout = () => Completer<void>().future; // hiç cevap gelmez
      await auth.logout();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.sessionMessage, isNull);
      expect(storage.token, isNull);
      expect(repo.calls, contains('logout'));
    });

    test('internet yokken de çalışır (FR-08)', () async {
      setUpAuth(token: 't');
      await auth.restoreSession();
      repo.onLogout = () async => throw const AppException.network();
      await auth.logout();
      await Future<void>.delayed(Duration.zero);
      expect(auth.status, AuthStatus.signedOut);
      expect(storage.token, isNull);
    });
  });

  test('parola değişince zorunluluk kalkar, oturum sürer (FR-04)', () async {
    setUpAuth(token: 't');
    repo.onFetchMe = () async => sampleUser(mustChangePassword: true);
    await auth.restoreSession();
    expect(auth.mustChangePassword, isTrue);
    await auth.changePassword(currentPassword: 'a', newPassword: 'b');
    expect(auth.mustChangePassword, isFalse);
    expect(auth.status, AuthStatus.signedIn);
  });

  test('parola değişince yeni token saklanır: sunucu eskisini artık reddeder '
      '(FR-05)', () async {
    setUpAuth(token: 't');
    await auth.restoreSession();
    await auth.changePassword(currentPassword: 'a', newPassword: 'b');
    expect(storage.token, 'yenilenen-token');
    expect(auth.status, AuthStatus.signedIn);
  });

  test('parola değişirken çıkış yapıldıysa gelen token saklanmaz '
      '(FR-05, FR-08)', () async {
    setUpAuth(token: 't');
    await auth.restoreSession();
    final answer = Completer<String>();
    repo.onChangePassword = () => answer.future;
    final change = auth.changePassword(currentPassword: 'a', newPassword: 'b');
    await auth.logout();
    answer.complete('geç-gelen-token');
    await change;
    expect(storage.token, isNull);
    expect(auth.status, AuthStatus.signedOut);
  });

  test('yeni token saklanamazsa giriş ekranına dönülür, hata sayılmaz '
      '(FR-05, FR-07)', () async {
    setUpAuth(token: 't');
    await auth.restoreSession();
    storage.failOnWrite = true;
    await auth.changePassword(currentPassword: 'a', newPassword: 'b');
    expect(storage.token, isNull);
    expect(auth.status, AuthStatus.signedOut);
    expect(auth.sessionMessage, AppErrorMessages.sessionExpired);
  });

  test(
    'parola değişimi hata verirse zorunluluk kalmaya devam eder (FR-04)',
    () async {
      setUpAuth(token: 't');
      repo.onFetchMe = () async => sampleUser(mustChangePassword: true);
      await auth.restoreSession();
      repo.onChangePassword = () async => throw const AppException.server();
      await expectLater(
        auth.changePassword(currentPassword: 'a', newPassword: 'b'),
        throwsA(isA<AppException>()),
      );
      expect(auth.mustChangePassword, isTrue);
    },
  );
}
