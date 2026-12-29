import 'dart:io';

import 'package:dio/io.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/main.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/providers/settings_provider.dart';
import 'package:itops_mobile/repositories/auth_repository.dart';
import 'package:itops_mobile/services/api_client.dart';
import 'package:itops_mobile/services/list_cache.dart';
import 'package:itops_mobile/services/settings_storage.dart';
import 'package:itops_mobile/services/token_storage.dart';
import 'package:itops_mobile/widgets/titleless_page.dart';

import 'run_plan.dart';
import 'write_guard.dart';

/// Gerçek uygulamayı gerçek sunucuyla açar ve kullanıcı gibi kullanır.
///
/// Dokunuş bir kez yapılır, istek yeniden denenmez: cevabı gelmeyen istek ikinci kayıt açabilirdi.
class AppRobot {
  AppRobot._(this.tester, this.plan, this.guard, this.api);

  static const _step = Duration(milliseconds: 100);
  static final _timeout = Duration(seconds: Platform.isAndroid ? 40 : 10);

  /// Ücretsiz sunucunun uyanması (docs/03).
  static const _wakeTimeout = Duration(seconds: 150);

  final WidgetTester tester;
  final RunPlan plan;
  final WriteGuard guard;
  final ApiClient api;

  /// `main()` ile aynı kurulum; tek fark, araya giren [WriteGuard]. Oturumsuz ve tanıtımsız başlar.
  static Future<AppRobot> launch(
    WidgetTester tester,
    RunPlan plan,
    List<WriteRule> rules,
  ) async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    final config = AppConfig.fromEnvironment();
    if (config.normalizedBaseUrl != plan.apiBaseUrl) {
      fail(
        'Uygulama ${config.normalizedBaseUrl} adresine bağlı, plan ${plan.apiBaseUrl} için',
      );
    }
    await initializeFormatters();
    // Mac'teki yerel denemede eklentiler yoktur.
    final onPhone = Platform.isAndroid;
    // Profile sürümünde `enterText` yalnızca test klavyesiyle çalışır; telefonun klavyesi açılmaz.
    if (onPhone) tester.testTextInput.register();
    final TokenStorage tokens = onPhone
        ? SecureTokenStorage()
        : _MemoryTokenStorage();
    await tokens.delete();
    final guard = WriteGuard(IOHttpClientAdapter(), rules);
    final api = ApiClient(
      config: config,
      tokenStorage: tokens,
      httpClientAdapter: guard,
    );
    final repository = AuthRepository(api);
    final auth = AuthProvider(repository: repository, tokenStorage: tokens)
      ..attachTo(api);
    final settings = SettingsProvider(
      onPhone ? PrefsSettingsStorage() : _MemorySettingsStorage(),
    );
    await settings.load();
    if (!settings.introSeen) await settings.markIntroSeen();
    await tester.pumpWidget(
      ItOpsApp(
        key: UniqueKey(),
        config: config,
        apiClient: api,
        authRepository: repository,
        authProvider: auth,
        settings: settings,
        listStorage: onPhone ? PrefsListStorage() : _MemoryListStorage(),
      ),
    );
    final robot = AppRobot._(tester, plan, guard, api);
    await robot.waitFor(_loginButton, timeout: _wakeTimeout);
    return robot;
  }

  static final _loginButton = find.widgetWithText(FilledButton, 'Giriş yap');

  // --------------------------------------------------------------- bekleme

  /// [finder] görünene kadar bekler. Bekçi ihlal gördüyse hemen durur.
  Future<void> waitFor(Finder finder, {Duration? timeout}) =>
      _until(() => finder.evaluate().isNotEmpty, '$finder', timeout: timeout);

  Future<void> waitForText(String text) => waitFor(find.textContaining(text));

  Future<void> waitGone(Finder finder) =>
      _until(() => finder.evaluate().isEmpty, '$finder kaybolmalı');

  Future<void> _until(
    bool Function() isDone,
    String what, {
    Duration? timeout,
  }) async {
    final limit = timeout ?? _timeout;
    final watch = Stopwatch()..start();
    while (true) {
      await tester.pump(_step);
      if (guard.violation case final violation?) fail('DUR: $violation');
      if (isDone()) return;
      if (watch.elapsed > limit) {
        fail('$what beklendi, gelmedi. Ekranda: ${_visibleTexts()}');
      }
    }
  }

  /// Hata mesajı için etiketler. Yazı alanlarının içeriği (parola) bilerek okunmaz.
  String _visibleTexts() => find
      .byType(Text)
      .hitTestable()
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .nonNulls
      .take(40)
      .join(' | ');

  /// Geçiş animasyonu biter. `pumpAndSettle` kullanılmaz: yükleniyor göstergesi hiç durmaz.
  Future<void> settle() async {
    for (var i = 0; i < (Platform.isAndroid ? 6 : 4); i++) {
      await tester.pump(_step);
    }
  }

  // --------------------------------------------------------------- işlemler

  /// Görünür yapar ve bir kez dokunur.
  Future<void> tap(Finder finder) async {
    await waitFor(finder);
    await settle();
    await tester.ensureVisible(finder.first);
    await settle();
    await waitFor(finder.hitTestable());
    await tester.tap(finder.hitTestable().first);
    await settle();
  }

  Future<void> tapText(String text) => tap(find.text(text));

  Future<void> tapButton(String label) => tap(
    find.ancestor(
      of: find.text(label),
      matching: find.bySubtype<ButtonStyleButton>(),
    ),
  );

  /// Onay penceresindeki düğme; aynı yazı arkadaki ekranda da olabilir.
  Future<void> tapInDialog(String label) => tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, label),
    ),
  );

  Future<void> tapInSheet(String label) => tap(
    find.descendant(of: find.byType(BottomSheet), matching: find.text(label)),
  );

  Future<void> enter(String label, String text) async {
    final field = find.widgetWithText(TextField, label);
    await waitFor(field);
    await tester.ensureVisible(field);
    await settle();
    await tester.enterText(field, text);
    await settle();
  }

  /// Sayfadaki tek arama kutusu.
  Future<void> enterFirst(String text) async {
    await waitFor(find.byType(TextField).hitTestable());
    await tester.enterText(find.byType(TextField).hitTestable().first, text);
    await closeKeyboard();
  }

  /// Sayfalı listede satır görünene kadar kaydırır.
  Future<void> scrollTo(Finder row) async {
    final list = find.byType(Scrollable).hitTestable();
    await waitFor(list);
    for (var i = 0; i < 20 && row.evaluate().isEmpty; i++) {
      await tester.drag(list.last, const Offset(0, -300));
      await settle();
    }
    await waitFor(row);
  }

  Future<void> closeKeyboard() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle();
  }

  // --------------------------------------------------------------- gezinme

  GoRouter get _router =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  String get location =>
      _router.routerDelegate.currentConfiguration.last.matchedLocation;

  Future<void> waitForLocation(Pattern location) => _until(
    () => location.matchAsPrefix(this.location)?.end == this.location.length,
    'adres $location',
  );

  /// Kayıttan sonra açılan detayın numarası.
  Future<int> waitForNewRecord(String section) async {
    await waitForLocation(RegExp('$section/\\d+'));
    return int.parse(location.split('/').last);
  }

  /// Adres elle yazılmış gibi gider.
  Future<void> goTo(String location) async {
    _router.go(location);
    await settle();
  }

  Future<void> openTab(String label) async {
    await tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
  }

  Future<void> waitForPage(String name) => waitFor(
    find.byWidgetPredicate((widget) {
      if (widget is TitlelessPage) return widget.name == name;
      final title = widget is AppBar ? widget.title : null;
      return title is Text && title.data == name;
    }, description: '"$name" sayfası'),
  );

  // --------------------------------------------------------------- oturum

  /// Parola yalnızca giriş ekranı görüldükten sonra yazılır, bir kez gönderilir: yanlış parola
  /// yeniden denenirse hesap kilitlenir.
  Future<void> signIn(String email) async {
    await waitFor(_loginButton);
    expect(location, '/login');
    guard
      ..allow(WriteRule('POST', '/v1/auth/login', max: 1))
      ..allow(WriteRule('POST', '/v1/auth/logout', max: 1));
    await enter('E-posta *', email);
    await enter('Parola *', plan.password);
    await closeKeyboard();
    await tap(_loginButton);
    await waitForLocation('/home');
  }

  Future<void> signOut() async {
    await goTo('/home');
    await openTab('Diğer');
    await tap(find.widgetWithText(ListTile, 'Ayarlar'));
    await tapText('Çıkış yap');
    await waitFor(_loginButton);
  }

  /// İsteği uygulamanın kendi istemcisiyle gönderir; 403 değilse senaryo durur (R15).
  Future<void> expectForbidden(String method, String path) async {
    guard.expectForbidden(method, path);
    AppException? error;
    try {
      await switch (method) {
        'GET' => api.get(path),
        'POST' => api.post(path, data: <String, dynamic>{}),
        'PUT' => api.put(path, data: <String, dynamic>{}),
        'PATCH' => api.patch(path, data: <String, dynamic>{}),
        'DELETE' => api.delete(path),
        _ => throw ArgumentError(method),
      };
    } on AppException catch (e) {
      error = e;
    }
    if (guard.violation case final violation?) fail('DUR: $violation');
    expect(error?.type, AppErrorType.forbidden, reason: '$method $path');
  }
}

class _MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}

class _MemoryListStorage implements ListStorage {
  final _data = <String, String>{};

  @override
  Future<Set<String>> keys() async => _data.keys.toSet();

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String text) async => _data[key] = text;

  @override
  Future<void> delete(Set<String> keys) async => keys.forEach(_data.remove);
}

class _MemorySettingsStorage implements SettingsStorage {
  @override
  Future<bool> readIntroSeen() async => true;

  @override
  Future<void> writeIntroSeen() async {}

  @override
  Future<String?> readThemeMode() async => null;

  @override
  Future<void> writeThemeMode(String name) async {}
}
