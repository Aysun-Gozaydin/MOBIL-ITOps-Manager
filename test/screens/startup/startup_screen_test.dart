import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/providers/startup_provider.dart';
import 'package:itops_mobile/screens/startup/startup_screen.dart';
import 'package:itops_mobile/widgets/app_mark.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_health_repository.dart';

void main() {
  late FakeHealthRepository repository;
  late StartupProvider provider;

  Future<void> pumpView(WidgetTester tester, {bool configured = true}) async {
    repository = FakeHealthRepository();
    // Gerçek süreler: 5 sn sonra uyanma mesajı, 120 sn sınır.
    provider = StartupProvider(
      repository: repository,
      isConfigured: configured,
      restoreSession: () async {},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider.value(
          value: provider,
          child: const StartupView(),
        ),
      ),
    );
    provider.check();
    await tester.pump();
  }

  testWidgets(
    'ilk 5 sn "bağlanılıyor", sonra "Sunucu uyanıyor" ve geçen saniye '
    '(FR-67)',
    (tester) async {
      await pumpView(tester);
      expect(find.text('Sunucuya bağlanılıyor...'), findsOneWidget);
      expect(find.byType(AppMark), findsOneWidget);
      expect(find.text('ITOps Mobile'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.pump(const Duration(seconds: 6));
      expect(
        find.text('Sunucu uyanıyor, bu bir dakika kadar sürebilir'),
        findsOneWidget,
      );
      expect(find.text('6 sn'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      repository.completer.complete(sampleHealth);
      await tester.pump();
      expect(provider.status, StartupStatus.ready);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('120 sn\'de cevap yoksa hata ve "Tekrar dene" (FR-67)', (
    tester,
  ) async {
    await pumpView(tester);
    await tester.pump(const Duration(seconds: 121));
    await tester.pump();
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T16 ${size.width.toInt()} dp, %130 yazı: dört durumda taşma '
        'yok (FR-67, NFR-05)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpView(tester);
      await tester.pump(const Duration(seconds: 6)); // uyanıyor
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 121)); // hata
      await tester.pump();
      await tester.ensureVisible(find.text('Tekrar dene'));
      expect(tester.takeException(), isNull);
      await pumpView(tester, configured: false);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('adres yoksa nasıl çalıştırılacağı anlatılır (FR-67)', (
    tester,
  ) async {
    await pumpView(tester, configured: false);
    expect(find.text('Sunucu adresi ayarlanmamış'), findsOneWidget);
    expect(repository.calls, 0);
  });
}
