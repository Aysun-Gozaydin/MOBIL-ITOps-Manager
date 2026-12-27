import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

const _first = 'Cihazlarınız elinizin altında';
const _second = 'Sorun mu var? Talep açın';
const _third = 'Rolünüze göre çalışır';

/// T12: tanıtım (FR-68, AC-24).
void main() {
  final login = find.text('Giriş yap');

  Future<AppHarness> openFirstTime(WidgetTester tester) async {
    setScreen(tester, const Size(400, 800));
    final app = AppHarness(introSeen: false);
    await app.pump(tester);
    return app;
  }

  testWidgets('ilk açılışta üç sayfa, sonunda giriş; ikinci açılışta yok', (
    tester,
  ) async {
    final app = await openFirstTime(tester);
    expect(find.text(_first), findsOneWidget);
    await tapAndSettle(tester, find.text('İleri'));
    expect(find.text(_second), findsOneWidget);
    expect(find.bySemanticsLabel('Sayfa 2 / 3'), findsOneWidget);
    await tapAndSettle(tester, find.text('İleri'));
    expect(find.text(_third), findsOneWidget);
    expect(find.text('Atla').hitTestable(), findsNothing);
    await tapAndSettle(tester, find.text('Başla'));
    expect(login, findsOneWidget);
    expect(app.settingsStorage.introSeen, isTrue);

    await tester.pumpWidget(const SizedBox());
    final again = AppHarness(introSeen: app.settingsStorage.introSeen);
    await again.pump(tester);
    expect(find.text(_first), findsNothing);
    expect(login, findsOneWidget);
  });

  testWidgets('açık temada durum çubuğu simgeleri koyu (emülatörde bulundu)', (
    tester,
  ) async {
    await openFirstTime(tester);
    // Açılış ekranı simgeleri beyaz yapar; tanıtım geri çevirmezse görünmezler.
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tapAndSettle(tester, find.text('Atla'));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('"Atla" girişi açar ve bir daha gösterilmez', (tester) async {
    final app = await openFirstTime(tester);
    await tapAndSettle(tester, find.text('Atla'));
    expect(login, findsOneWidget);
    expect(app.settingsStorage.introSeen, isTrue);
  });

  testWidgets('yana kaydırılır; geri tuşu önceki sayfaya döner', (
    tester,
  ) async {
    await openFirstTime(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(_second), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_first), findsOneWidget);
  });

  testWidgets('okunamazsa giriş açılır; yazılamazsa da akış sürer', (
    tester,
  ) async {
    setScreen(tester, const Size(400, 800));
    final app = AppHarness(introSeen: false);
    app.settingsStorage.failsToRead = true;
    await app.pump(tester);
    expect(login, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final other = AppHarness(introSeen: false);
    other.settingsStorage.failsToWrite = true;
    await other.pump(tester);
    await tapAndSettle(tester, find.text('Atla'));
    expect(login, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final introSeen in [true, false]) {
    testWidgets('Yardım\'dan açılınca Yardım\'a döner '
        '(${introSeen ? 'görülmüş' : 'hiç görülmemiş'})', (tester) async {
      setScreen(tester, const Size(400, 800));
      final app = AppHarness(token: 't', introSeen: introSeen);
      app.repo.onFetchMe = () async => sampleUser();
      await app.pump(tester);
      await tapAndSettle(tester, find.text('Diğer'));
      await tapAndSettle(tester, find.text('Yardım'));
      // Düğme soruların altındadır; liste uzun olduğu için ekrana kaydırılınca oluşur.
      final replay = find.text('Tanıtımı yeniden göster');
      await tester.scrollUntilVisible(
        replay,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapAndSettle(tester, replay);
      expect(find.text(_first), findsOneWidget);
      await tapAndSettle(tester, find.text('Atla'));
      expect(find.widgetWithText(AppBar, 'Yardım'), findsOneWidget);
      expect(find.text(_first), findsNothing);
      expect(app.settingsStorage.introSeen, isTrue);
    });
  }

  testWidgets('animasyonlar kapalıyken sayfa anında değişir (AC-27)', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openFirstTime(tester);
    await tester.tap(find.text('İleri'));
    await tester.pump();
    await tester.pump();
    expect(find.text(_second), findsOneWidget);
    expect(find.text(_first), findsNothing);
  });

  for (final size in checkedSizes) {
    testWidgets('T16 ${size.width.toInt()} dp, %130 yazı: taşma yok', (
      tester,
    ) async {
      setScreen(tester, size, textScale: 1.3);
      await AppHarness(introSeen: false).pump(tester);
      for (final button in ['İleri', 'İleri', 'Başla']) {
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, find.text(button));
      }
      expect(login, findsOneWidget);
    });
  }
}
