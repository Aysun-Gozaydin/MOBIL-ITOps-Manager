import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/providers/startup_provider.dart';
import 'package:itops_mobile/screens/startup/startup_screen.dart';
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
    'ilk 5 sn "bağlanılıyor", sonra "Sunucu uyanıyor" ve geçen saniye',
    (tester) async {
      await pumpView(tester);
      expect(find.text('Sunucuya bağlanılıyor...'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      expect(
        find.text('Sunucu uyanıyor, bu bir dakika kadar sürebilir'),
        findsOneWidget,
      );
      expect(find.text('6 sn'), findsOneWidget);

      repository.completer.complete(sampleHealth);
      await tester.pump();
      expect(find.text('Sunucu hazır'), findsOneWidget);
      expect(find.text('neondb'), findsOneWidget);
      expect(find.text('18.7 (fc890652)'), findsOneWidget);
      expect(find.text('60'), findsOneWidget);
    },
  );

  testWidgets('120 sn\'de cevap yoksa hata ve "Tekrar dene"', (tester) async {
    await pumpView(tester);
    await tester.pump(const Duration(seconds: 121));
    await tester.pump();
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('adres yoksa nasıl çalıştırılacağı anlatılır', (tester) async {
    await pumpView(tester, configured: false);
    expect(find.text('Sunucu adresi ayarlanmamış'), findsOneWidget);
    expect(repository.calls, 0);
  });
}
