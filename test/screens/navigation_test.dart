import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';

import '../fakes/pump_app.dart';
import '../fakes/sample_user.dart';
import '../fakes/screen_helpers.dart';

void _setSize(WidgetTester tester, Size size, {required double textScale}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Finder _tab(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail),
  matching: find.text(label),
);

Finder _title(String text) => pageTitle(text);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Boyut verilmezse telefon genişliğinde açar (testin varsayılanı 800 dp'dir).
Future<AppHarness> _open(
  WidgetTester tester,
  String role, {
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  _setSize(tester, size, textScale: textScale);
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: role);
  await app.pump(tester);
  return app;
}

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last));

void main() {
  // Rol → alt menü, "Diğer" satırları, görünmemesi gerekenler (elle yazıldı).
  const menus = {
    'ADMIN': (
      ['Ana sayfa', 'Cihazlar', 'Talepler', 'Bildirimler', 'Diğer'],
      [
        'Zimmetler',
        'Bakımlar',
        'Raporlar',
        'Kullanıcılar',
        'Kategoriler',
        'Departmanlar',
        'Denetim kaydı',
        'Profil',
        'Ayarlar',
        'Yardım',
        'Hakkında',
      ],
    ),
    'IT_STAFF': (
      ['Ana sayfa', 'Cihazlar', 'Talepler', 'Bildirimler', 'Diğer'],
      [
        'Zimmetler',
        'Bakımlar',
        'Raporlar',
        'Kullanıcılar',
        'Kategoriler',
        'Profil',
        'Ayarlar',
        'Yardım',
        'Hakkında',
      ],
    ),
    'EMPLOYEE': (
      ['Ana sayfa', 'Cihazlarım', 'Taleplerim', 'Bildirimler', 'Diğer'],
      ['Zimmetlerim', 'Profil', 'Ayarlar', 'Yardım', 'Hakkında'],
    ),
  };

  menus.forEach((role, menu) {
    testWidgets('T03 $role ekranda doğru menüyü görür (FR-09, AC-05)', (
      tester,
    ) async {
      await _open(tester, role);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect([
        for (final d in bar.destinations) (d as NavigationDestination).label,
      ], menu.$1);

      await _tap(tester, _tab('Diğer'));
      final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
      expect([for (final t in tiles) (t.title! as Text).data], menu.$2);
    });
  });

  testWidgets('henüz yapılmamış sekme boş sayfa gösterir (FR-09)', (
    tester,
  ) async {
    await _open(tester, 'EMPLOYEE');
    for (final label in ['Bildirimler']) {
      await _tap(tester, _tab(label));
      expect(_title(label), findsOneWidget);
      expect(find.byType(AppListRow), findsOneWidget);
    }
  });

  testWidgets('T13 "Diğer" satırı tam ekran açılır, "Geri" Türkçedir', (
    tester,
  ) async {
    await _open(tester, 'ADMIN');
    await _tap(tester, _tab('Diğer'));
    await _tap(tester, find.text('Bakımlar'));
    expect(_title('Bakımlar'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _tap(tester, find.byTooltip('Geri'));
    expect(_title('Diğer'), findsOneWidget);
  });

  testWidgets('T04 EMPLOYEE yetkisiz adreste ana sayfada kalır (R13)', (
    tester,
  ) async {
    await _open(tester, 'EMPLOYEE');
    for (final location in ['/maintenance', '/reports', '/users', '/users/5']) {
      await _tap(tester, _tab('Diğer'));
      _router(tester).go(location);
      await tester.pumpAndSettle();
      expect(_title('Ana sayfa'), findsOneWidget, reason: location);
      expect(tester.takeException(), isNull);
    }
    // Bildirimden gelir gibi üstüne açmak da işe yaramaz.
    _router(tester).push('/maintenance');
    await tester.pumpAndSettle();
    expect(_title('Bakımlar'), findsNothing);
    expect(_title('Ana sayfa'), findsOneWidget);
  });

  testWidgets('T04 tanımsız adres: oturum varsa ana sayfa, yoksa giriş (R13)', (
    tester,
  ) async {
    final app = await _open(tester, 'ADMIN');
    _router(tester).go('/yok');
    await tester.pumpAndSettle();
    expect(_title('Ana sayfa'), findsOneWidget);

    await app.auth.logout();
    await tester.pumpAndSettle();
    _router(tester).go('/yok');
    await tester.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('T14 "Diğer": bilgi, parola ekranı ve çıkış (FR-05, FR-08)', (
    tester,
  ) async {
    final app = await _open(tester, 'IT_STAFF');
    await _tap(tester, _tab('Diğer'));
    expect(find.text('Deneme Kişi'), findsOneWidget);
    expect(find.text('BT Personeli'), findsOneWidget);
    expect(find.text('Parolamı değiştir'), findsNothing);
    await _tap(tester, find.text('Deneme Kişi'));
    expect(_title('Profil'), findsOneWidget);
    await _tap(tester, find.text('Parolamı değiştir'));
    expect(_title('Parola değiştirme'), findsOneWidget);
    await _tap(tester, find.byTooltip('Geri'));
    await _tap(tester, find.byTooltip('Geri'));
    expect(find.text('Çıkış yap'), findsNothing);
    await _tap(tester, find.text('Ayarlar'));
    await _tap(tester, find.text('Çıkış yap'));
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(app.storage.token, isNull);
  });

  testWidgets('çıkıştan sonra başka rolle girince menü değişir (FR-09)', (
    tester,
  ) async {
    final app = await _open(tester, 'ADMIN');
    await _tap(tester, _tab('Cihazlar'));
    await app.auth.logout();
    await tester.pumpAndSettle();
    app.repo.onFetchMe = () async => sampleUser();
    await app.auth.login(email: 'a@b.c', password: 'x');
    await tester.pumpAndSettle();
    expect(_title('Ana sayfa'), findsOneWidget);
    expect(_tab('Cihazlarım'), findsOneWidget);
    expect(_tab('Cihazlar'), findsNothing);
  });

  testWidgets('T11 yatayda çentik boşluğu içerikte ikinci kez uygulanmaz '
      '(NFR-05)', (tester) async {
    tester.view.padding = const FakeViewPadding(left: 50);
    tester.view.viewPadding = const FakeViewPadding(left: 50);
    await _open(tester, 'ADMIN', size: const Size(914, 411));
    // Başlık kartı ile ray arasında yalnızca kenar boşluğu vardır, 50'lik çentik yoktur.
    expect(
      tester.getTopLeft(find.byType(GradientHeader)).dx -
          tester.getTopRight(find.byType(NavigationRail)).dx,
      inInclusiveRange(16, 17),
    );
  });

  for (final (size, isRail) in const [
    (Size(360, 640), false),
    (Size(599, 800), false),
    (Size(600, 800), true),
    (Size(800, 1000), true),
    (Size(640, 360), true), // yatay telefon
  ]) {
    testWidgets('T11 ${size.width.toInt()}×${size.height.toInt()} dp, %130 '
        'yazı: doğru menü, taşma yok (NFR-05)', (tester) async {
      await _open(tester, 'ADMIN', size: size, textScale: 1.3);
      expect(
        find.byType(NavigationRail),
        isRail ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(NavigationBar),
        isRail ? findsNothing : findsOneWidget,
      );
      await _tap(tester, _tab('Bildirimler'));
      expect(find.byType(AppListRow), findsOneWidget);
      await _tap(tester, _tab('Diğer'));
      await tester.ensureVisible(find.text('Hakkında'));
      expect(tester.takeException(), isNull);
    });
  }
}
