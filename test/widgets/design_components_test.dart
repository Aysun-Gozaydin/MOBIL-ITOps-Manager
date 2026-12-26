import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_haptics.dart';
import 'package:itops_mobile/core/app_motion.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/widgets/animated_count.dart';
import 'package:itops_mobile/widgets/app_illustration.dart';
import 'package:itops_mobile/widgets/app_refresh.dart';
import 'package:itops_mobile/widgets/app_sheet.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/async_view.dart';
import 'package:itops_mobile/widgets/form_widgets.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';
import 'package:itops_mobile/widgets/initials_avatar.dart';
import 'package:itops_mobile/widgets/module_badge.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

Widget _app(Widget child, {bool still = false, double textScale = 1}) =>
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: page!,
      ),
      home: Scaffold(body: child),
    );

AsyncView _view(ViewStatus status, {AppException? error}) => AsyncView(
  status: status,
  error: error,
  onRetry: () {},
  emptyMessage: 'Henüz talebiniz yok',
  emptyHint: 'Yeni talep açarak başlayın',
  builder: (_) => const Text('VERİ'),
);

ModulePalette _palette(AppModule module) =>
    AppTheme.light.extension<ModuleColors>()!.of(module);

void main() {
  setUpAll(initializeFormatters);

  testWidgets('T04 NFR-10 her durum tonunda farklı ikon ve yazı', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            for (final tone in StatusTone.values)
              StatusChip(label: 'Durum ${tone.name}', tone: tone),
          ],
        ),
      ),
    );
    final icons = StatusTone.values.map(StatusChip.iconOf).toSet();
    expect(icons, hasLength(StatusTone.values.length));
    for (final tone in StatusTone.values) {
      expect(find.byIcon(StatusChip.iconOf(tone)), findsOneWidget);
      expect(find.text('Durum ${tone.name}'), findsOneWidget);
    }
  });

  group('T05 NFR-01 iskelet', () {
    testWidgets('veri gelince kaybolur ve hareket durur (NFR-13)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(_view(ViewStatus.loading)));
      expect(find.byType(AppSkeleton), findsOneWidget);
      expect(find.bySemanticsLabel('Yükleniyor'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isTrue);

      await tester.pumpWidget(_app(_view(ViewStatus.data)));
      await tester.pumpAndSettle();
      expect(find.byType(AppSkeleton), findsNothing);
      expect(find.text('VERİ'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      semantics.dispose();
    });

    testWidgets('animasyonlar kapalıyken ışık durur (NFR-12)', (tester) async {
      await tester.pumpWidget(_app(const SkeletonList(), still: true));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(find.byType(ShaderMask), findsNothing);
      expect(find.byType(SkeletonBox), findsWidgets);
    });

    testWidgets('kısa ekranda taşmaz (NFR-05)', (tester) async {
      tester.view.physicalSize = const Size(640, 200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final page in const [SkeletonList(), SkeletonDetail()]) {
        await tester.pumpWidget(_app(page));
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('T06 NFR-01 boş ve hata durumunun çizimi', () {
    IllustrationKind kind(WidgetTester tester) =>
        tester.widget<AppIllustration>(find.byType(AppIllustration)).kind;

    testWidgets('boş: açıklama yapılacak işi söyler', (tester) async {
      await tester.pumpWidget(_app(_view(ViewStatus.empty)));
      expect(kind(tester), IllustrationKind.empty);
      expect(find.text('Yeni talep açarak başlayın'), findsOneWidget);
    });

    testWidgets('internet yok ve sunucu hatası ayrı çizilir', (tester) async {
      await tester.pumpWidget(
        _app(_view(ViewStatus.error, error: const AppException.network())),
      );
      expect(kind(tester), IllustrationKind.offline);
      expect(find.text('Tekrar dene'), findsOneWidget);

      await tester.pumpWidget(
        _app(_view(ViewStatus.error, error: const AppException.server())),
      );
      expect(kind(tester), IllustrationKind.error);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });
  });

  group('T07 NFR-12 hareket', () {
    testWidgets('sayı 350 ms içinde hedefe varır; okuyucu son değeri okur', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(const AnimatedCount(value: 40)));
      expect(find.text('0'), findsOneWidget);
      expect(find.bySemanticsLabel('40'), findsOneWidget);
      await tester.pump(AppMotion.long);
      expect(find.text('40'), findsOneWidget);

      // Yenilemede sıfırdan değil, eski sayıdan devam eder.
      await tester.pumpWidget(_app(const AnimatedCount(value: 50)));
      expect(find.text('40'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('50'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('animasyonlar kapalıyken sayı hemen görünür', (tester) async {
      await tester.pumpWidget(
        _app(const AnimatedCount(value: 40), still: true),
      );
      await tester.pump();
      expect(find.text('40'), findsOneWidget);
    });

    for (final still in [false, true]) {
      testWidgets('panel ${still ? 'anında' : '300 ms içinde'} açılır', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            still: still,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppSheet<void>(
                  context: context,
                  title: 'Filtrele',
                  builder: (_) => const Text('İçerik'),
                ),
                child: const Text('Aç'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Aç'));
        await tester.pump();
        await tester.pump(still ? Duration.zero : AppMotion.medium);
        final top = tester.getTopLeft(find.text('Filtrele')).dy;
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.text('Filtrele')).dy, top);
        expect(find.text('İçerik'), findsOneWidget);
      });
    }
  });

  group('T09 geri bildirim', () {
    late List<Object?> haptics;

    setUp(() {
      haptics = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments);
            }
            return null;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    testWidgets('seçim, başarı ve uyarı titreşimleri farklıdır', (_) async {
      await AppHaptics.selection();
      await AppHaptics.success();
      await AppHaptics.warning();
      expect(haptics, [
        'HapticFeedbackType.selectionClick',
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.heavyImpact',
      ]);
    });

    Future<int Function()> showUndo(WidgetTester tester) async {
      var undone = 0;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showUndoMessage(
                context,
                'Durum değişti',
                onUndo: () => undone++,
              ),
              child: const Text('Değiştir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Değiştir'));
      await tester.pumpAndSettle();
      return () => undone;
    }

    testWidgets('"Geri al" işlemi bir kez çağırır (NFR-08)', (tester) async {
      final undone = await showUndo(tester);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(undone(), 1);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(find.text('Durum değişti'), findsNothing);
    });

    testWidgets('dokunulmazsa mesaj kendiliğinden kapanır', (tester) async {
      final undone = await showUndo(tester);
      await tester.pump(AppMotion.undoWindow);
      await tester.pumpAndSettle();
      expect(find.text('Geri al'), findsNothing);
      expect(undone(), 0);
    });
  });

  group('T17 ortak parçalar', () {
    test('baş harfler Türkçe büyütülür', () {
      expect(InitialsAvatar.initialsOf('ışıl işler'), 'Iİ');
      expect(InitialsAvatar.initialsOf('  Ayşe Nur  Çelik '), 'AÇ');
      expect(InitialsAvatar.initialsOf('şule'), 'Ş');
      expect(InitialsAvatar.initialsOf(' '), '');
    });

    testWidgets('avatar adı okutur, adı yoksa kişi ikonu gösterir', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(const InitialsAvatar(name: 'Can Demir')));
      expect(find.text('CD'), findsOneWidget);
      expect(find.bySemanticsLabel('Can Demir'), findsOneWidget);
      await tester.pumpWidget(_app(const InitialsAvatar(name: '')));
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      semantics.dispose();
    });

    testWidgets(
      'iki modülün rozeti ve düğmesi aynı anda açıkken detaya geçilir',
      (tester) async {
        await tester.pumpWidget(
          _app(
            Column(
              children: [
                for (final module in [AppModule.assets, AppModule.tickets]) ...[
                  ModuleBadge(module: module, icon: Icons.circle, heroId: 12),
                  ModuleFab(
                    module: module,
                    icon: Icons.add,
                    label: module.name,
                    onPressed: () {},
                  ),
                ],
              ],
            ),
          ),
        );
        final tags = tester
            .widgetList<Hero>(find.byType(Hero))
            .map((hero) => hero.tag);
        expect(tags.toSet(), hasLength(4));
        expect(tags, containsAll(['assets-12', 'tickets-12']));

        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(
                  body: ModuleBadge(
                    module: AppModule.assets,
                    icon: Icons.circle,
                    heroId: 12,
                  ),
                ),
              ),
            );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('FAB ve yenileme göstergesi modül renginde (NFR-02)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          AppRefresh(
            module: AppModule.tickets,
            onRefresh: () async {},
            child: ListView(
              children: [
                ModuleFab(
                  module: AppModule.tickets,
                  icon: Icons.add,
                  label: 'Yeni talep',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );
      final accent = _palette(AppModule.tickets).accent;
      expect(
        tester
            .widget<FloatingActionButton>(find.byType(FloatingActionButton))
            .backgroundColor,
        accent,
      );
      expect(
        tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .backgroundColor,
        accent,
      );
    });

    testWidgets('zaman çizelgesi verilen sırayı korur', (tester) async {
      await tester.pumpWidget(
        _app(
          AppTimeline(
            entries: [
              TimelineEntry(
                icon: Icons.build_outlined,
                title: 'İkinci',
                time: DateTime(2026, 12, 26, 14, 30),
                details: const ['Durum: Açık → İşlemde'],
                actor: 'Test Kişisi',
              ),
              TimelineEntry(
                icon: Icons.add,
                title: 'Birinci',
                time: DateTime(2026, 12, 25, 9),
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.text('İkinci')).dy,
        lessThan(tester.getTopLeft(find.text('Birinci')).dy),
      );
      expect(find.text('26.12.2026 14:30 · Test Kişisi'), findsOneWidget);
      expect(find.text('25.12.2026 09:00'), findsOneWidget);
      expect(find.text('Durum: Açık → İşlemde'), findsOneWidget);
    });

    testWidgets('360 dp ve %130 yazıda taşma yok (NFR-05)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          textScale: 1.3,
          const GradientHeader(
            title: 'Merhaba, Abdurrahman Karaosmanoğlu',
            subtitle: 'Bilgi teknolojileri destek uzmanı',
            leading: InitialsAvatar(name: 'Abdurrahman Karaosmanoğlu'),
            trailing: StatusChip(label: 'Bakımda', tone: StatusTone.warning),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
