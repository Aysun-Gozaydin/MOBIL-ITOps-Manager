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
    await _open(tester, size: const Size(400, 1600));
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
    await _open(tester, size: const Size(400, 1600));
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
      responses: {'$_path/1/read': networkError},
    );
    await tap(tester, find.textContaining('Duyuru'));
    expect(find.byType(SnackBar), findsNothing);
    expect(_row(tester, 'Duyuru').isUnread, isTrue);
    await tap(tester, find.byTooltip('Bildirim işlemleri'));
    await tap(tester, find.text('Okundu yap'));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(_row(tester, 'Duyuru').isUnread, isTrue);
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
}
