import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_mark.dart';
import 'package:itops_mobile/widgets/form_widgets.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

/// Alt menüde de "Ana sayfa" yazdığı için sayfanın adına bakılır.
final _homeTitle = pageTitle('Ana sayfa');

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

String _textOf(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(_field(label)).controller!.text;

void main() {
  Future<void> fillLogin(WidgetTester tester) async {
    await tester.enterText(_field('E-posta *'), 'a@b.c');
    await tester.enterText(_field('Parola *'), 'parola');
  }

  group('giriş', () {
    testWidgets('T11 boş form gönderilmez, hata alan altında (FR-01)', (
      tester,
    ) async {
      final app = AppHarness();
      await app.pump(tester);
      await _tap(tester, 'Giriş yap');
      expect(find.text('E-posta zorunludur'), findsOneWidget);
      expect(find.text('Parola zorunludur'), findsOneWidget);
      expect(app.repo.calls, isEmpty);
    });

    testWidgets(
      'başarılı giriş ana sayfayı, çıkış girişi açar (FR-01, FR-08)',
      (tester) async {
        final app = AppHarness();
        app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
        await app.pump(tester);
        await fillLogin(tester);
        await _tap(tester, 'Giriş yap');
        expect(_homeTitle, findsOneWidget);
        await _tap(tester, 'Diğer');
        expect(find.text('Deneme Kişi'), findsOneWidget);
        expect(find.text('BT Personeli'), findsOneWidget);

        await _tap(tester, 'Ayarlar');
        await _tap(tester, 'Çıkış yap');
        expect(find.text('Giriş yap'), findsOneWidget);
        expect(app.storage.token, isNull);
      },
    );

    testWidgets(
      'T04 401: mesaj formda, parola temizlenir, e-posta kalır (FR-01)',
      (tester) async {
        final app = AppHarness();
        app.repo.onLogin = () async =>
            throw const AppException(AppErrorType.unauthorized, 'Hatalı giriş');
        await app.pump(tester);
        await fillLogin(tester);
        await _tap(tester, 'Giriş yap');
        expect(find.text('Hatalı giriş'), findsOneWidget);
        expect(_textOf(tester, 'Parola *'), isEmpty);
        expect(_textOf(tester, 'E-posta *'), 'a@b.c');

        await tester.enterText(_field('Parola *'), 'x');
        await tester.pump();
        expect(find.text('Hatalı giriş'), findsNothing);
      },
    );

    testWidgets('ağ hatası SnackBar, girilenler korunur (NFR-04)', (
      tester,
    ) async {
      final app = AppHarness();
      app.repo.onLogin = () async => throw const AppException.network();
      await app.pump(tester);
      await fillLogin(tester);
      await _tap(tester, 'Giriş yap');
      expect(
        find.widgetWithText(SnackBar, AppErrorMessages.network),
        findsOneWidget,
      );
      expect(_textOf(tester, 'Parola *'), 'parola');
    });

    testWidgets(
      'T11 gönderirken düğme kilitli; 5 sn sonra uyanma mesajı (FR-01)',
      (tester) async {
        final app = AppHarness();
        final completer = Completer<String>();
        app.repo.onLogin = () => completer.future;
        await app.pump(tester);
        await fillLogin(tester);
        await tester.tap(find.text('Giriş yap'));
        await tester.pump();
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed, isNull);
        expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
        await tester.pump(const Duration(seconds: 6));
        expect(find.textContaining('Sunucu uyanıyor'), findsOneWidget);
        completer.complete('t');
        await tester.pumpAndSettle();
        expect(_homeTitle, findsOneWidget);
        expect(app.repo.calls.where((c) => c == 'login'), hasLength(1));
      },
    );

    testWidgets('parola gizli yazılır, düğmeyle gösterilir', (tester) async {
      await AppHarness().pump(tester);
      bool hidden() => tester
          .widget<EditableText>(
            find.descendant(
              of: _field('Parola *'),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;
      expect(hidden(), isTrue);
      await tester.tap(find.byTooltip('Parolayı göster'));
      await tester.pump();
      expect(hidden(), isFalse);
    });
  });

  group('oturum', () {
    testWidgets('token geçerliyse doğrudan ana sayfa (FR-06)', (tester) async {
      await AppHarness(token: 't').pump(tester);
      expect(_homeTitle, findsOneWidget);
    });

    testWidgets('T07 süre dolmuşsa giriş ekranında açıklama (FR-07)', (
      tester,
    ) async {
      final app = AppHarness(token: 't');
      app.repo.onFetchMe = () async => throw const AppException(
        AppErrorType.sessionExpired,
        AppErrorMessages.sessionExpired,
      );
      await app.pump(tester);
      expect(find.text('Giriş yap'), findsOneWidget);
      expect(find.text(AppErrorMessages.sessionExpired), findsOneWidget);

      // Yeni denemede eski mesaj kalkar.
      app.repo.onLogin = () async =>
          throw const AppException(AppErrorType.unauthorized, 'Hatalı giriş');
      await fillLogin(tester);
      await _tap(tester, 'Giriş yap');
      expect(find.text(AppErrorMessages.sessionExpired), findsNothing);
      expect(find.text('Hatalı giriş'), findsOneWidget);
    });

    testWidgets('açılışta ağ hatası: Tekrar dene, token kalır (FR-06)', (
      tester,
    ) async {
      final app = AppHarness(token: 't');
      app.repo.onFetchMe = () async => throw const AppException.network();
      await app.pump(tester);
      expect(find.text('Tekrar dene'), findsOneWidget);
      expect(app.storage.token, 't');

      app.repo.onFetchMe = () async => sampleUser();
      await _tap(tester, 'Tekrar dene');
      expect(_homeTitle, findsOneWidget);
    });
  });

  group('kayıt', () {
    Future<void> openRegister(WidgetTester tester) =>
        _tap(tester, 'Hesabım yok, kayıt ol');

    testWidgets('T11 kurallar alan altında gösterilir (FR-02)', (tester) async {
      final app = AppHarness();
      await app.pump(tester);
      await openRegister(tester);
      await tester.enterText(_field('E-posta *'), 'bozuk');
      await tester.enterText(_field('Parola *'), 'kisa');
      await tester.enterText(_field('Parola tekrarı *'), 'baska');
      await _tap(tester, 'Başvuru yap');
      expect(find.text('Geçerli bir e-posta girin'), findsOneWidget);
      expect(find.text('Parola en az 8 karakter olmalıdır'), findsOneWidget);
      expect(find.text('Parolalar eşleşmiyor'), findsOneWidget);
      expect(app.repo.calls, isEmpty);
    });

    testWidgets('T12 başvuru sonrası backend cümlesi ve girişe dönüş (FR-03)', (
      tester,
    ) async {
      final app = AppHarness();
      app.repo.onRegister = () async => 'Onaydan sonra giriş yapabilirsiniz.';
      await app.pump(tester);
      await openRegister(tester);
      await tester.enterText(_field('E-posta *'), 'a@b.c');
      await tester.enterText(_field('Parola *'), '12345678');
      await tester.enterText(_field('Parola tekrarı *'), '12345678');
      await _tap(tester, 'Başvuru yap');
      expect(find.text('Onaydan sonra giriş yapabilirsiniz.'), findsOneWidget);
      expect(find.text('Başvuru yap'), findsNothing);
      await _tap(tester, 'Giriş ekranına dön');
      expect(find.text('Giriş yap'), findsOneWidget);
    });

    testWidgets(
      'backend alan hatası alanın altında, düzeltince kalkar (NFR-03)',
      (tester) async {
        final app = AppHarness();
        app.repo.onRegister = () async => throw const AppException(
          AppErrorType.validation,
          'Doğrulama hatası',
          fieldErrors: {'email': 'Sunucu e-posta hatası'},
        );
        await app.pump(tester);
        await openRegister(tester);
        await tester.enterText(_field('E-posta *'), 'a@b.c');
        await tester.enterText(_field('Parola *'), '12345678');
        await tester.enterText(_field('Parola tekrarı *'), '12345678');
        await _tap(tester, 'Başvuru yap');
        expect(find.text('Sunucu e-posta hatası'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        await tester.enterText(_field('E-posta *'), 'd@b.c');
        await tester.pump();
        expect(find.text('Sunucu e-posta hatası'), findsNothing);
      },
    );
  });

  group('parola değiştirme', () {
    Future<void> fill(
      WidgetTester tester, {
      String next = 'yeni-parola',
    }) async {
      await tester.enterText(_field('Mevcut parola *'), 'eski-parola');
      await tester.enterText(_field('Yeni parola *'), next);
      await tester.enterText(_field('Yeni parola tekrarı *'), next);
      await _tap(tester, 'Parolayı değiştir');
    }

    testWidgets('T13 zorunlu kip: geri yok, bitince ana sayfa (FR-04)', (
      tester,
    ) async {
      final app = AppHarness(token: 't');
      app.repo.onFetchMe = () async => sampleUser(mustChangePassword: true);
      await app.pump(tester);
      expect(find.text('Parola değiştirme'), findsOneWidget);
      expect(find.textContaining('Geçici parolayla'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      await fill(tester);
      expect(_homeTitle, findsOneWidget);
      expect(find.text('Parolanız değiştirildi'), findsOneWidget);
    });

    testWidgets('T13 zorunlu kipte çıkış yapılabilir (FR-04, FR-08)', (
      tester,
    ) async {
      final app = AppHarness(token: 't');
      app.repo.onFetchMe = () async => sampleUser(mustChangePassword: true);
      await app.pump(tester);
      await _tap(tester, 'Çıkış yap');
      expect(find.text('Giriş yap'), findsOneWidget);
    });

    testWidgets(
      'T13 isteğe bağlı kip: geri var, bitince önceki ekran (FR-05)',
      (tester) async {
        final app = AppHarness(token: 't');
        await app.pump(tester);
        await _tap(tester, 'Diğer');
        await _tap(tester, 'Profil');
        await _tap(tester, 'Parolamı değiştir');
        expect(find.byType(BackButton), findsOneWidget);
        expect(find.text('Çıkış yap'), findsNothing);
        await fill(tester);
        expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
        expect(find.text('Parolanız değiştirildi'), findsOneWidget);
      },
    );

    testWidgets('eskisiyle aynı parola gönderilmez (FR-05)', (tester) async {
      final app = AppHarness(token: 't');
      await app.pump(tester);
      await _tap(tester, 'Diğer');
      await _tap(tester, 'Profil');
      await _tap(tester, 'Parolamı değiştir');
      await fill(tester, next: 'eski-parola');
      expect(
        find.text('Yeni parola mevcut parolayla aynı olamaz'),
        findsOneWidget,
      );
      expect(app.repo.calls, isNot(contains('changePassword')));
    });

    testWidgets('mevcut parola hatalıysa SnackBar, ekran açık kalır (FR-05)', (
      tester,
    ) async {
      final app = AppHarness(token: 't');
      app.repo.onChangePassword = () async => throw const AppException(
        AppErrorType.validation,
        'Mevcut parola hatalı',
      );
      await app.pump(tester);
      await _tap(tester, 'Diğer');
      await _tap(tester, 'Profil');
      await _tap(tester, 'Parolamı değiştir');
      await fill(tester);
      expect(
        find.widgetWithText(SnackBar, 'Mevcut parola hatalı'),
        findsOneWidget,
      );
      expect(find.text('Parola değiştirme'), findsOneWidget);
    });
  });

  for (final width in [360.0, 800.0]) {
    testWidgets(
      'T14 ekranlar ${width.toInt()} dp ve %130 yazıda taşmaz (NFR-05)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final app = AppHarness();
        app.repo.onLogin = () async =>
            throw const AppException(AppErrorType.unauthorized, 'Hatalı giriş');
        app.repo.onFetchMe = () async => sampleUser(mustChangePassword: true);
        await app.pump(tester);
        await fillLogin(tester);
        await _tap(tester, 'Giriş yap');
        // Alanlar kartın içindedir; genişlik kuralı karta uygulanır.
        final formWidth = tester.getSize(find.byType(FormCard)).width;
        expect(formWidth, width == 360 ? 328 : 560);
        expect(tester.getSize(_field('E-posta *')).width, formWidth - 32);

        await _tap(tester, 'Hesabım yok, kayıt ol');
        await _tap(tester, 'Başvuru yap');
        expect(tester.takeException(), isNull);

        app.repo.onLogin = () async => 't';
        // Geri düğmesi marka alanındadır, sayfayla birlikte kayar.
        await tester.ensureVisible(find.byTooltip('Geri'));
        await tester.tap(find.byTooltip('Geri'));
        await tester.pumpAndSettle();
        await fillLogin(tester);
        await _tap(tester, 'Giriş yap');
        await _tap(tester, 'Parolayı değiştir');
        expect(find.text('Mevcut parola zorunludur'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  group('T31 K32 giriş ve kayıt düzeni', () {
    void setPhone(WidgetTester tester) =>
        setScreen(tester, const Size(360, 800));

    testWidgets('marka alanı büyük, içerik ekranı doldurur, ad okunur (K31)', (
      tester,
    ) async {
      setPhone(tester);
      await AppHarness().pump(tester);
      expect(find.byType(AppBar), findsNothing);
      expect(pageTitle('Giriş'), findsOneWidget);
      expect(tester.getSize(find.byType(AppMark)).height, 96);
      expect(
        tester.getTopLeft(find.byType(GradientSurface)).dy,
        lessThanOrEqualTo(48),
      );
      final last = find.text('Hesabım yok, kayıt ol');
      expect(tester.getBottomLeft(last).dy, greaterThan(720));
      expect(tester.takeException(), isNull);
    });

    for (final (name, open) in [('giriş', false), ('kayıt', true)]) {
      testWidgets('klavye açılınca $name formu kaymadan görünür', (
        tester,
      ) async {
        setPhone(tester);
        await AppHarness().pump(tester);
        if (open) await _tap(tester, 'Hesabım yok, kayıt ol');
        await tester.tap(_field('E-posta *'));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(scroll.position.pixels, 0);
        final button = find.byType(FilledButton);
        expect(
          tester.getBottomLeft(button).dy,
          lessThanOrEqualTo(open ? 540 : 500),
        );
        // Yazarken alan yerinden sökülmez, odak kalır.
        await tester.enterText(_field('E-posta *'), 'a@b.c');
        expect(_textOf(tester, 'E-posta *'), 'a@b.c');
        expect(tester.takeException(), isNull);
      });
    }
  });
}
