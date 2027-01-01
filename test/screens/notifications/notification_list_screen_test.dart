import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/module_badge.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_notifications.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _path = '/v1/notifications';
const _unreadCount = '/v1/notifications/unread-count';
const _readAll = '/v1/notifications/read-all';
const _route = '/notifications';

/// Yan ray da kaydırılabilir; aranan listedir.
final _scrollable = find.descendant(
  of: find.byType(CustomScrollView),
  matching: find.byType(Scrollable),
);

final _markAll = find.byTooltip('Tümünü okundu yap');

Future<AppHarness> _open(
  WidgetTester tester, {
  String role = 'ADMIN',
  List<Map<String, dynamic>>? rows,
  int unread = 3,
  Responses responses = const {},
  Size size = const Size(400, 800),
  double textScale = 1,
}) => openAt(
  tester,
  role,
  _route,
  size: size,
  textScale: textScale,
  responses: {
    _path: ok(pageJson(rows ?? allNotificationTypes(), total: 7)),
    _unreadCount: ok({'unread': unread}),
    ...responses,
  },
);

AppListRow _row(WidgetTester tester, String title) =>
    tester.widget(find.widgetWithText(AppListRow, title));

String _badge(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining(RegExp(r'^\d+$')).last).data!;

void main() {
  testWidgets('T08 yedi türün ikonu ve modülü, Türkçe metinler, önem etiketi '
      '(FR-41, NFR-04)', (tester) async {
    await _open(tester, size: const Size(400, 2000));
    expect(title('Bildirimler'), findsOneWidget);
    expect(find.text('7 bildirim'), findsOneWidget);
    expect(
      [
        for (final badge in tester.widgetList<ModuleBadge>(
          find.byType(ModuleBadge),
        ))
          (badge.module, badge.icon),
      ],
      [
        (AppModule.tickets, AppIcons.autorenew),
        (AppModule.tickets, AppIcons.confirmationNumber),
        (AppModule.assignments, AppIcons.assignmentInd),
        (AppModule.maintenance, AppIcons.eventBusy),
        (AppModule.maintenance, AppIcons.event),
        (AppModule.assets, AppIcons.verifiedUser),
        (AppModule.general, AppIcons.notifications),
      ],
    );
    for (final text in [
      'Talep durumu: Açık → İşlemde',
      'Ortak yazıcı kâğıt sıkıştırıyor',
      'A-0009 için bakım 13.12.2026 tarihinde yapılmalıydı.',
      'A-0010 için bakım 23.12.2026 tarihinde planlı.',
      'Dell Latitude 5440 garantisi 07.01.2027 tarihinde bitiyor.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.textContaining(RegExp('OPEN|gün kaldı|2026-')), findsNothing);
    expect(find.text('Acil'), findsNWidgets(2));
    expect(find.text('Önemli'), findsOneWidget);
  });

  testWidgets('T08 okunmamış satır renk olmadan da ayırt edilir '
      '(FR-41, NFR-10)', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, size: const Size(400, 2000));
    // Satır tek parça okunur: "Okunmamış" başlıktan önce gelir.
    expect(find.bySemanticsLabel(RegExp(r'Okunmamış\n?.*#12')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Okunmamış\n?.*Garanti')),
      findsNothing,
    );
    final unread = tester.widget<Text>(
      find.textContaining('Talebiniz güncellendi: #12'),
    );
    final read = tester.widget<Text>(find.textContaining('Garanti bitiyor'));
    expect(unread.style!.fontWeight, FontWeight.w700);
    expect(read.style!.fontWeight, FontWeight.w400);
    semantics.dispose();
  });

  test('T08 okunmamış zemininde yazı okunur (NFR-10, NFR-11)', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final colors = theme.colorScheme;
      final background = AppListRow.unreadColor(colors).computeLuminance();
      for (final text in [
        colors.onSurface,
        colors.onSurfaceVariant,
        colors.primary,
      ]) {
        final foreground = text.computeLuminance();
        final (high, low) = foreground > background
            ? (foreground, background)
            : (background, foreground);
        expect((high + 0.05) / (low + 0.05), greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('T08 yükleniyor, hata ve "Tekrar dene" (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'EMPLOYEE',
      _route,
      responses: {_path: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    pending.completeError(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_path] = ok(pageJson([notificationJson()]));
    await tap(tester, find.text('Tekrar dene'));
    expect(find.byType(AppListRow), findsOneWidget);
  });

  testWidgets('T08 boş durum rolüne göre, filtrede "Tümünü göster" '
      '(NFR-01)', (tester) async {
    for (final (role, hint) in [
      ('ADMIN', 'Size bir talep atandığında'),
      ('EMPLOYEE', 'Talebiniz güncellendiğinde'),
    ]) {
      final app = await _open(
        tester,
        role: role,
        unread: 0,
        responses: {_path: ok(pageJson([], total: 0, totalPages: 0))},
      );
      expect(find.text('Bildiriminiz yok'), findsOneWidget);
      expect(find.textContaining(hint), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Okunmamış'));
      expect(app.lastTo(_path).queryParameters, {
        'page': 0,
        'size': 20,
        'unread': true,
      });
      expect(find.text('Okunmamış bildiriminiz yok'), findsOneWidget);
      await tap(tester, find.text('Tümünü göster'));
      expect(app.lastTo(_path).queryParameters, {'page': 0, 'size': 20});
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T08 sekmeye yeniden girince ve uygulamaya dönünce liste '
      'yenilenir (FR-42)', (tester) async {
    final app = await _open(tester);
    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
    await tap(tester, tab('Talepler'));
    var before = app.requestCount(_path);
    await tap(tester, tab('Bildirimler'));
    expect(app.requestCount(_path), before + 1);
    before = app.requestCount(_path);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(app.requestCount(_path), before + 1);
  });

  testWidgets('T09 dokununca kayıt açılır, bildirim okundu olur; dönünce liste '
      'yerindedir (FR-43, FR-45)', (tester) async {
    final rows = [
      for (var id = 40; id > 20; id--)
        notificationJson(id: id, title: 'Bildirim $id'),
    ];
    final app = await _open(
      tester,
      role: 'EMPLOYEE',
      rows: rows,
      responses: {
        '$_path/25/read': ok({'unread': 2}),
      },
    );
    await tester.scrollUntilVisible(
      find.textContaining('Bildirim 25'),
      200,
      scrollable: _scrollable,
    );
    final lists = app.requestCount(_path);
    final counts = app.requestCount(_unreadCount);
    await tap(tester, find.textContaining('Bildirim 25'));
    expect(app.requests, contains('/v1/tickets/12'));
    expect(app.lastTo('$_path/25/read').method, 'PATCH');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_row(tester, 'Bildirim 25').isUnread, isFalse);
    expect(app.requestCount(_path), lists);
    expect(app.requestCount(_unreadCount), counts);
    expect(_badge(tester), '2');

    // Okunmuş bildirimde istek yeniden gitmez.
    await tap(tester, find.textContaining('Bildirim 25'));
    expect(app.requestCount('$_path/25/read'), 1);
  });

  testWidgets('T09 cihaz bildirimi cihazı açar, bağlantısız olan yalnızca '
      'okundu olur (FR-45)', (tester) async {
    final app = await _open(
      tester,
      rows: [
        notificationJson(id: 2, title: 'Cihaz', ticketId: null, assetId: 1),
        notificationJson(id: 1, title: 'Duyuru', ticketId: null),
      ],
      responses: {
        '$_path/2/read': ok({'unread': 1}),
        '$_path/1/read': ok({'unread': 0}),
      },
    );
    await tap(tester, find.textContaining('Duyuru'));
    expect(title('Bildirimler'), findsOneWidget);
    expect(_row(tester, 'Duyuru').isUnread, isFalse);
    await tap(tester, find.textContaining('Cihaz').first);
    expect(app.requests, contains('/v1/assets/1'));
  });

  testWidgets('T09 okundu isteği başarısızsa dokunmada mesaj yok, menüde var; '
      'satır okunmamış kalır (FR-43)', (tester) async {
    await _open(
      tester,
      rows: [notificationJson(ticketId: null, title: 'Duyuru')],
      responses: {'$_path/1/read': failure(500, 'x')},
    );
    await tap(tester, find.textContaining('Duyuru'));
    expect(find.byType(SnackBar), findsNothing);
    expect(_row(tester, 'Duyuru').isUnread, isTrue);
    await tap(tester, find.byTooltip('Bildirim işlemleri'));
    await tap(tester, find.text('Okundu yap'));
    expect(find.text(AppErrorMessages.server), findsOneWidget);
    expect(_row(tester, 'Duyuru').isUnread, isTrue);
  });

  testWidgets('T09 okundu yaparken internet kesilirse mesaj çıkar, satır '
      'okunmamış kalır ve yazma işlemleri kapanır (FR-43, FR-63)', (
    tester,
  ) async {
    await _open(
      tester,
      rows: [notificationJson(ticketId: null, title: 'Duyuru')],
      responses: {'$_path/1/read': networkError},
    );
    await tap(tester, find.byTooltip('Bildirim işlemleri'));
    await tap(tester, find.text('Okundu yap'));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(_row(tester, 'Duyuru').isUnread, isTrue);
    expect(find.textContaining('Çevrimdışı · '), findsOneWidget);
    expect(_row(tester, 'Duyuru').swipeAction, isNull);
  });

  testWidgets('T09 menüden okundu yapma kaydı açmaz; "Okunmamış" filtresinde '
      'satır yerinde kalır (FR-43)', (tester) async {
    final app = await _open(
      tester,
      rows: [notificationJson(title: 'Duyuru')],
      responses: {
        '$_path/1/read': ok({'unread': 6}),
      },
    );
    await tap(tester, find.widgetWithText(ChoiceChip, 'Okunmamış'));
    expect(find.text('7 okunmamış bildirim'), findsOneWidget);
    await tap(tester, find.byTooltip('Bildirim işlemleri'));
    await tap(tester, find.text('Okundu yap'));
    expect(app.requests, isNot(contains('/v1/tickets/12')));
    expect(_row(tester, 'Duyuru').isUnread, isFalse);
    expect(find.text('6 okunmamış bildirim'), findsOneWidget);
  });

  testWidgets('T09 bu sırada silinmiş bildirim listeden kalkar (FR-43)', (
    tester,
  ) async {
    await _open(
      tester,
      rows: [notificationJson(title: 'Duyuru')],
      responses: {'$_path/1/read': failure(404, 'Bildirim bulunamadı: 1')},
    );
    await tap(tester, find.byTooltip('Bildirim işlemleri'));
    await tap(tester, find.text('Okundu yap'));
    expect(find.byType(AppListRow), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('T10 tümünü okundu: "Vazgeç" istek göndermez, onay gönderir '
      '(FR-43, NFR-08)', (tester) async {
    final app = await _open(
      tester,
      responses: {
        _readAll: ok({'unread': 0}),
      },
    );
    await tap(tester, _markAll);
    expect(find.textContaining('3 okunmamış bildirim'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(app.requests, isNot(contains(_readAll)));

    final counts = app.requestCount(_unreadCount);
    await tap(tester, _markAll);
    await tap(tester, find.widgetWithText(FilledButton, 'Okundu yap'));
    expect(app.lastTo(_readAll).method, 'POST');
    expect(app.requestCount(_unreadCount), counts);
    expect(find.text('Bütün bildirimler okundu'), findsOneWidget);
    for (final row in tester.widgetList<AppListRow>(find.byType(AppListRow))) {
      expect(row.isUnread, isFalse);
    }
    // Okunmamış kalmayınca düğme pasiftir.
    expect(
      tester
          .widget<IconButton>(
            find
                .ancestor(of: _markAll, matching: find.byType(IconButton))
                .first,
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('T10 tümünü okundu başarısızsa satırlar değişmez (FR-43)', (
    tester,
  ) async {
    await _open(tester, responses: {_readAll: networkError});
    await tap(tester, _markAll);
    await tap(tester, find.widgetWithText(FilledButton, 'Okundu yap'));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(_row(tester, 'Talebiniz güncellendi: #12').isUnread, isTrue);
  });

  testWidgets('T10 "Tümünü okundu yap" adını ekran okuyucuya ve uzun basınca '
      'söyler; okunmamış yoksa soluktur (NFR-10)', (tester) async {
    final semantics = tester.ensureSemantics();
    Color iconColor() => tester
        .widget<RichText>(
          find.descendant(of: _markAll, matching: find.byType(RichText)),
        )
        .text
        .style!
        .color!;

    await _open(tester);
    expect(
      tester.getSemantics(_markAll),
      isSemantics(
        tooltip: 'Tümünü okundu yap',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    final active = iconColor();
    await tester.longPress(_markAll);
    await tester.pumpAndSettle();
    expect(find.text('Tümünü okundu yap'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _open(tester, unread: 0);
    expect(
      tester.getSemantics(_markAll),
      isSemantics(
        tooltip: 'Tümünü okundu yap',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    expect(iconColor().a, lessThan(active.a));
    semantics.dispose();
  });

  testWidgets(
    'T24 tarih bölümleri, göreli zaman; satır arası çizgi yok; ekran açıkken '
    'zaman ilerler (FR-41)',
    (tester) async {
      Map<String, dynamic> at(int id, DateTime local) => notificationJson(
        id: id,
        title: 'Bildirim $id',
        createdAt: local.toUtc().toIso8601String(),
      );
      final app = await _open(tester, rows: [], size: const Size(400, 1600));
      app.now = DateTime(2026, 12, 27, 14);
      app.responses[_path] = ok(
        pageJson([
          at(6, DateTime(2026, 12, 27, 13, 40)),
          at(5, DateTime(2026, 12, 27, 12)),
          at(4, DateTime(2026, 12, 26, 14, 5)),
          at(3, DateTime(2026, 12, 24, 9)),
          at(2, DateTime(2026, 12, 18, 9)),
          at(1, DateTime(2026, 12, 17, 9)),
        ]),
      );
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      const order = [
        'Bugün',
        '20 dakika önce',
        '2 saat önce',
        'Dün',
        'Dün 14:05',
        'Bu hafta',
        'Perşembe 09:00',
        'Daha eski',
        '18.12.2026 09:00',
        '17.12.2026 09:00',
      ];
      final tops = [
        for (final text in order) tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
      // Satırlar ayrı kartlardır, aralarında çizgi yoktur.
      expect(find.byType(Divider), findsNothing);

      final requests = app.requestCount(_path);
      app.now = DateTime(2026, 12, 27, 14, 1);
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('21 dakika önce'), findsOneWidget);
      expect(app.requestCount(_path), requests);
    },
  );

  for (final size in checkedSizes) {
    testWidgets('T13 ${size.width.toInt()}×${size.height.toInt()} dp, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await _open(tester, size: size, textScale: 1.3);
      await tester.scrollUntilVisible(
        find.textContaining('Sistem duyurusu'),
        200,
        scrollable: _scrollable,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('silme (FR-44)', () {
    const deletePath = '$_path/7';
    const first = 'Talebiniz güncellendi: #12';

    Future<AppHarness> openForDelete(WidgetTester tester) => _open(
      tester,
      responses: {
        deletePath: ok(null),
        '$_path/6': ok(null),
        '$_path/4': ok(null),
      },
    );

    Future<void> swipe(WidgetTester tester, String title) async {
      await tester.drag(find.text(title), const Offset(-380, 0));
      // Yalnızca kaydırma animasyonu; "Geri al" süresi dolmaz.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('T11 kaydırınca satır kalkar, "Geri al" yerine koyar, istek '
        'gitmez (NFR-08)', (tester) async {
      final app = await openForDelete(tester);
      await swipe(tester, first);
      expect(find.text(first), findsNothing);
      expect(find.text('Bildirim silindi'), findsOneWidget);
      expect(find.text('6 bildirim'), findsOneWidget);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text(first), findsOneWidget);
      expect(find.text('7 bildirim'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(app.requests, isNot(contains(deletePath)));
    });

    testWidgets('T11 süre dolunca istek bir kez gider, mesaj kapanır', (
      tester,
    ) async {
      final app = await openForDelete(tester);
      await swipe(tester, first);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(app.lastTo(deletePath).method, 'DELETE');
      expect(app.requestCount(deletePath), 1);
      expect(find.text('Geri al'), findsNothing);
    });

    testWidgets('T11 menüden silme; hatırlatmada yeniden gelebileceği yazar', (
      tester,
    ) async {
      final app = await openForDelete(tester);
      final row = find.widgetWithText(AppListRow, 'Bakım gecikti: A-0009');
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: row,
          matching: find.byTooltip('Bildirim işlemleri'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Sil'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(row, findsNothing);
      expect(
        find.text('Bildirim silindi. İş tamamlanmadıysa yeniden gelebilir.'),
        findsOneWidget,
      );
      expect(app.requests, isNot(contains('$_path/4')));
      await tester.pump(const Duration(seconds: 7));
      expect(app.requestCount('$_path/4'), 1);
      await tester.pumpAndSettle();
    });

    testWidgets('T11 arka arkaya iki silme: ilki hemen gider, "Geri al" '
        'sonuncuyu getirir', (tester) async {
      final app = await openForDelete(tester);
      await swipe(tester, first);
      await swipe(tester, 'Size talep atandı: #18');
      expect(app.requestCount(deletePath), 1);
      // Eski mesaj kapanır, yenisi açılır.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Geri al'), findsOneWidget);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Size talep atandı: #18'), findsOneWidget);
      expect(find.text(first), findsNothing);
      expect(app.requests, isNot(contains('$_path/6')));
    });

    testWidgets('T11 silinemezse satır döner ve kullanıcı görür', (
      tester,
    ) async {
      final app = await openForDelete(tester);
      app.responses[deletePath] = networkError;
      await swipe(tester, first);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(first), findsOneWidget);
      expect(
        find.text('Bildirim silinemedi. ${AppErrorMessages.network}'),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('T11 ekran okuyucu kaydırmadan silebilir (NFR-10)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final app = await openForDelete(tester);
      final widget = tester.widget<Semantics>(
        find
            .descendant(
              of: find.widgetWithText(AppListRow, first),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Semantics &&
                    (w.properties.customSemanticsActions?.isNotEmpty ?? false),
              ),
            )
            .first,
      );
      final action = widget.properties.customSemanticsActions!.entries.single;
      expect(action.key.label, 'Sil');
      action.value();
      await tester.pump(const Duration(seconds: 7));
      expect(app.requestCount(deletePath), 1);
      await tester.pumpAndSettle();
      semantics.dispose();
    });

    for (final (name, closing, returning) in const [
      (
        'arka plana geçince',
        [AppLifecycleState.inactive, AppLifecycleState.hidden],
        [AppLifecycleState.inactive, AppLifecycleState.resumed],
      ),
      (
        'kapanınca',
        [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.detached,
        ],
        [AppLifecycleState.resumed],
      ),
    ]) {
      testWidgets('T23 $name bekleyen silme hemen ve bir kez gider', (
        tester,
      ) async {
        final app = await openForDelete(tester);
        await swipe(tester, first);
        expect(app.requests, isNot(contains(deletePath)));
        lifecycle(tester, closing);
        // `dio` isteği sıfır süreli bir sayaçla başlatır; 6 saniye dolmuş değildir.
        await tester.pump(const Duration(milliseconds: 10));
        expect(app.requestCount(deletePath), 1);
        lifecycle(tester, returning);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(app.requestCount(deletePath), 1);
        // Sahte sunucu kaydı hâlâ dönse de silinen satır geri gelmez.
        expect(find.text(first), findsNothing);
        expect(find.text('Geri al'), findsNothing);
      });
    }

    testWidgets('T23 geri alındıysa veya silme yoksa arka planda istek '
        'gitmez', (tester) async {
      final app = await openForDelete(tester);
      await swipe(tester, first);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pumpAndSettle();
      expect(app.sent.where((r) => r.method == 'DELETE'), isEmpty);
    });
  });
}
