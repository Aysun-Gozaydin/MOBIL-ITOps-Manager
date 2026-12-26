import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_haptics.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/core/app_motion.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/widgets/animated_count.dart';
import 'package:itops_mobile/widgets/app_card.dart';
import 'package:itops_mobile/widgets/app_illustration.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/app_search_bar.dart';
import 'package:itops_mobile/widgets/app_refresh.dart';
import 'package:itops_mobile/widgets/app_sheet.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/async_view.dart';
import 'package:itops_mobile/widgets/drawn_check.dart';
import 'package:itops_mobile/widgets/form_widgets.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';
import 'package:itops_mobile/widgets/initials_avatar.dart';
import 'package:itops_mobile/widgets/module_badge.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/pressable.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/sparkline.dart';
import 'package:itops_mobile/widgets/stat_card.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

Widget _app(
  Widget child, {
  bool still = false,
  double textScale = 1,
  bool dark = false,
}) => MaterialApp(
  theme: dark ? AppTheme.dark : AppTheme.light,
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

  test('T04 talep ikonları birbirinden ve cihazdan ayrı; ⚠ yalnızca sorunda '
      '(NFR-10, K33)', () {
    IconData assetIcon(AssetStatus status) =>
        StatusChip.iconOf(StatusChip.toneOf(status));
    final tickets = TicketStatus.values.map(StatusChip.ticketIconOf);
    expect(tickets.toSet(), hasLength(TicketStatus.values.length));
    // Çözüldü ile Müsait, Kapalı ile Emekli aynı anlamda olduğu için ikonu paylaşır.
    for (final status in [
      TicketStatus.open,
      TicketStatus.inProgress,
      TicketStatus.waiting,
    ]) {
      expect(
        AssetStatus.values.map(assetIcon),
        isNot(contains(StatusChip.ticketIconOf(status))),
        reason: status.name,
      );
    }
    expect(tickets, isNot(contains(AppIcons.warning)));
    expect(assetIcon(AssetStatus.inMaintenance), AppIcons.warning);
    // Etiket gerçekten bu ikonu kullanır.
    expect(StatusChip.ticket(TicketStatus.waiting).icon, AppIcons.hourglassTop);
  });

  group('arama çubuğu (K34)', () {
    BoxDecoration surface(WidgetTester tester) =>
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(AppSearchBar),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;

    testWidgets('iki kullanım aynı yüzeyde; koyuda gölge yok', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      for (final dark in [false, true]) {
        final seen = <(double, int)>{};
        for (final bar in [
          AppSearchBar.link(hint: 'Ara', onTap: () {}),
          AppSearchBar.field(
            hint: 'Ara',
            controller: controller,
            onChanged: (_) {},
          ),
        ]) {
          await tester.pumpWidget(_app(bar, dark: dark));
          await tester.pumpAndSettle();
          seen.add((
            tester.getSize(find.byType(Pressable)).height,
            surface(tester).boxShadow!.length,
          ));
          expect(find.text('Ara'), findsOneWidget);
        }
        expect(seen, {(56, dark ? 0 : 1)});
      }
    });

    testWidgets('yazınca temizleme düğmesi çıkar, adı ekran okuyucuda okunur', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final changes = <String>[];
      await tester.pumpWidget(
        _app(
          AppSearchBar.field(
            hint: 'Talep ara…',
            controller: controller,
            onChanged: changes.add,
          ),
        ),
      );
      expect(find.byTooltip('Aramayı temizle'), findsNothing);
      await tester.enterText(find.byType(TextField), 'ağ');
      await tester.pump();
      expect(find.bySemanticsLabel(RegExp('Talep ara')), findsOneWidget);
      await tester.tap(find.byTooltip('Aramayı temizle'));
      await tester.pump();
      expect(changes, ['ağ', '']);
      expect(controller.text, '');
      semantics.dispose();
    });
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
      expect(InitialsAvatar.initialsOf('Işıl İnce'), 'Iİ');
      expect(InitialsAvatar.initialsOf('ışıl işler'), 'Iİ');
      expect(InitialsAvatar.initialsOf('İpek Irmak'), 'İI');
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
      expect(find.byIcon(AppIcons.person), findsOneWidget);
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
                  ModuleBadge(module: module, icon: AppIcons.home, heroId: 12),
                  ModuleFab(
                    module: module,
                    icon: AppIcons.add,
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
                    icon: AppIcons.home,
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
                  icon: AppIcons.add,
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
                icon: AppIcons.build,
                title: 'İkinci',
                time: DateTime(2026, 12, 26, 14, 30),
                details: const ['Durum: Açık → İşlemde'],
                actor: 'Test Kişisi',
              ),
              TimelineEntry(
                icon: AppIcons.add,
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

  group('T18 T19 kart', () {
    List<BoxShadow>? shadows(WidgetTester tester) =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byType(AppCard),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration)
            .boxShadow;

    StatCard card({List<int> trend = const [], int count = 7}) => StatCard(
      module: AppModule.tickets,
      icon: AppIcons.confirmationNumber,
      count: count,
      title: 'Açık talep',
      openLabel: 'Açık talep listesini aç',
      isAlert: true,
      trend: trend,
      trendLabel: 'Son 6 ayda açılan',
      onTap: () {},
    );

    testWidgets('açık temada iki katmanlı gölge, koyuda gölge yok (K16)', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const AppCard(child: Text('A'))));
      expect(shadows(tester), hasLength(2));
      await tester.pumpWidget(
        _app(const AppCard(child: Text('A')), dark: true),
      );
      await tester.pumpAndSettle();
      expect(shadows(tester), isEmpty);
    });

    testWidgets('mini grafik yalnızca seri varsa çizilir (K17)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final trend in [
        const <int>[],
        const [4],
      ]) {
        await tester.pumpWidget(_app(card(trend: trend)));
        expect(find.byType(Sparkline), findsNothing);
      }
      await tester.pumpWidget(_app(card(trend: const [3, 5, 2, 8, 6, 4])));
      await tester.pumpAndSettle();
      expect(find.byType(Sparkline), findsOneWidget);
      expect(find.text('Son 6 ayda açılan'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Son 6 ayda açılan: ilk 3, son 4')),
        findsOneWidget,
      );
      // Bütün değerler aynıyken de çizilir.
      await tester.pumpWidget(_app(card(trend: const [0, 0, 0])));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('kartın tamamı dokunulur, ok ve açıklama görünür (K29)', (
      tester,
    ) async {
      var opened = 0;
      Widget card({List<int> trend = const []}) => StatCard(
        module: AppModule.assets,
        icon: AppIcons.devices,
        count: 3,
        title: 'Arızalı',
        openLabel: 'Arızalı listesini aç',
        note: 'Onarım bekleyen cihazlar',
        trend: trend,
        onTap: () => opened++,
      );
      await tester.pumpWidget(_app(card()));
      expect(find.text('Onarım bekleyen cihazlar'), findsOneWidget);
      expect(find.byIcon(AppIcons.chevronRight), findsOneWidget);
      await tester.tap(find.text('Arızalı'));
      expect(opened, 1);
      await tester.pumpWidget(_app(card(trend: const [1, 2])));
      expect(find.text('Onarım bekleyen cihazlar'), findsNothing);
      expect(find.byIcon(AppIcons.chevronRight), findsOneWidget);
      expect(find.byType(Sparkline), findsOneWidget);
    });

    testWidgets('uyarı rengi yalnızca sayı 0 değilse; ayrı ünlem yok (K30)', (
      tester,
    ) async {
      Color? number() => tester
          .widget<Text>(find.textContaining(RegExp(r'^\d+$')))
          .style
          ?.color;
      final error = AppTheme.light.colorScheme.error;
      await tester.pumpWidget(_app(card(count: 0)));
      expect(number(), isNot(error));
      await tester.pumpWidget(_app(card(count: 2)));
      await tester.pumpAndSettle();
      expect(number(), error);
      expect(find.byIcon(AppIcons.error), findsNothing);
    });
  });

  group('T20 T21 FR-75 liste satırı', () {
    late int opened;
    late int swiped;

    Widget row({bool canSwipe = true}) => AppListRow(
      leading: IconBox(
        icon: SpecType.computer.icon,
        colors: SpecType.computer.colors(Brightness.light),
      ),
      title: 'Lenovo ThinkPad T14 Gen 5 Taşınabilir İş İstasyonu',
      details: 'A-0004 · Dizüstü Bilgisayar',
      trailing: const StatusChip(label: 'Müsait', tone: StatusTone.positive),
      onTap: () => opened++,
      swipeAction: canSwipe
          ? RowSwipeAction(
              icon: AppIcons.swapHoriz,
              label: 'Durum',
              module: AppModule.assets,
              onTriggered: () => swiped++,
            )
          : null,
    );

    setUp(() => opened = swiped = 0);

    testWidgets('kaydırma işlemi açar, satır yerinde kalır', (tester) async {
      await tester.pumpWidget(_app(row()));
      await tester.drag(find.byType(AppListRow), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect((swiped, opened), (1, 0));
      expect(find.byType(StatusChip), findsOneWidget);
      // Sağa kaydırma bir şey yapmaz.
      await tester.drag(find.byType(AppListRow), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(swiped, 1);
      await tester.tap(find.byType(AppListRow));
      expect(opened, 1);
    });

    testWidgets('işlem verilmezse satır kaymaz', (tester) async {
      await tester.pumpWidget(_app(row(canSwipe: false)));
      expect(find.byType(Dismissible), findsNothing);
    });

    testWidgets('%130 yazıda etiket alta geçer, taşma yok (NFR-05)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final title = find.textContaining('Lenovo');
      final chip = find.byType(StatusChip);
      await tester.pumpWidget(_app(row()));
      expect(
        tester.getTopLeft(chip).dx,
        greaterThan(tester.getTopRight(title).dx),
      );
      await tester.pumpWidget(_app(row(), textScale: 1.3));
      expect(
        tester.getTopLeft(chip).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('T22 NFR-12 basma ve onay', () {
    for (final still in [false, true]) {
      testWidgets('basınca %97${still ? ', animasyonsuz' : ''}', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          _app(
            still: still,
            Center(
              child: AppCard(onTap: () => taps++, child: const Text('Kart')),
            ),
          ),
        );
        Finder inCard() => find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(ScaleTransition),
        );
        double value() => tester.widget<ScaleTransition>(inCard()).scale.value;
        expect(value(), 1);
        final press = await tester.startGesture(
          tester.getCenter(find.text('Kart')),
        );
        // Basmanın kaydırma olmadığı anlaşılana kadar beklenir.
        await tester.pump(kPressTimeout);
        await tester.pump();
        if (!still) await tester.pump(AppMotion.short);
        expect(value(), closeTo(AppSizes.pressedScale, 0.001));
        await press.up();
        await tester.pumpAndSettle();
        expect(value(), 1);
        expect(taps, 1);
      });

      testWidgets('onay işareti çizilir${still ? ', animasyonsuz' : ''}', (
        tester,
      ) async {
        final haptics = <Object?>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        double progress() => tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((paint) => paint.painter)
            .whereType<CheckPainter>()
            .single
            .progress;
        await tester.pumpWidget(
          _app(
            still: still,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showSuccessMessage(context, 'Kaydedildi'),
                child: const Text('Kaydet'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Kaydet'));
        await tester.pump();
        expect(progress(), still ? 1 : 0);
        await tester.pump(AppMotion.long);
        expect(progress(), 1);
        expect(find.text('Kaydedildi'), findsOneWidget);
        expect(haptics, ['HapticFeedbackType.lightImpact']);
      });
    }
  });

  test('T23 NFR-01 çizimlerde renkli zemin yok, çizgi 2 dp (K21)', () {
    const line = Color(0xFF111111);
    const accent = Color(0xFF222222);
    const fill = Color(0xFF333333);
    for (final kind in IllustrationKind.values) {
      final canvas = TestRecordingCanvas();
      IllustrationPainter(
        kind: kind,
        line: line,
        accent: accent,
        fill: fill,
      ).paint(canvas, const Size.square(AppSizes.illustration));
      final paints = [
        for (final call in canvas.invocations)
          ...call.invocation.positionalArguments.whereType<Paint>(),
      ];
      expect(paints, isNotEmpty, reason: kind.name);
      for (final paint in paints) {
        if (paint.style == PaintingStyle.fill) {
          // Paint rengi 32 bit sayıyla tutar; 8 bitlik karşılığı karşılaştırılır.
          expect(paint.color.toARGB32(), fill.toARGB32(), reason: kind.name);
        } else {
          expect(paint.strokeWidth, 2, reason: kind.name);
        }
      }
    }
  });
}
