import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'assets/asset_test_helpers.dart';

/// T17: Android geri tuşu (docs/05 "Geçiş kuralları", docs/modules/dashboard.md).
void main() {
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Uygulamadan çıkma isteklerini sayar.
  List<String> watchExit(WidgetTester tester) {
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  int selectedTab(WidgetTester tester) {
    final bar = find.byType(NavigationBar);
    return bar.evaluate().isNotEmpty
        ? tester.widget<NavigationBar>(bar).selectedIndex
        : tester
              .widget<NavigationRail>(find.byType(NavigationRail))
              .selectedIndex!;
  }

  for (final (role, size) in const [
    ('ADMIN', Size(400, 800)),
    ('IT_STAFF', Size(800, 1000)),
    ('EMPLOYEE', Size(400, 800)),
  ]) {
    testWidgets('T17 $role: her sekmeden önce Ana sayfaya, oradan çıkış '
        '(FR-09)', (tester) async {
      final exits = watchExit(tester);
      await openAt(tester, role, '/home', size: size);
      for (final (index, route) in const [
        (1, '/assets'),
        (2, '/tickets'),
        (3, '/notifications'),
        (4, '/more'),
      ]) {
        GoRouter.of(tester.element(find.byType(Scaffold).last)).go(route);
        await tester.pumpAndSettle();
        expect(selectedTab(tester), index);
        await back(tester);
        expect(selectedTab(tester), 0, reason: route);
        expect(exits, isEmpty, reason: route);
      }
      await back(tester);
      expect(exits, hasLength(1));
    });
  }

  testWidgets('T17 detay açıkken önce detay, sonra sekme kapanır', (
    tester,
  ) async {
    final exits = watchExit(tester);
    await openAt(tester, 'ADMIN', '/tickets');
    await tap(tester, find.text('Laptop ekranı titriyor'));
    expect(title('Talep #12'), findsOneWidget);
    await back(tester);
    expect(title('Talepler'), findsOneWidget);
    expect(selectedTab(tester), 2);
    await back(tester);
    expect(selectedTab(tester), 0);
    expect(exits, isEmpty);
  });

  testWidgets('T17 "Diğer" bölümünden "Diğer" sayfasına dönülür', (
    tester,
  ) async {
    await openAt(tester, 'ADMIN', '/more');
    await tap(tester, find.text('Zimmetler'));
    expect(title('Zimmetler'), findsOneWidget);
    await back(tester);
    expect(selectedTab(tester), 4);
  });

  testWidgets('T17 formda kaydedilmemiş değişiklik onayı korunur (NFR-08)', (
    tester,
  ) async {
    final exits = watchExit(tester);
    await openAt(tester, 'ADMIN', '/tickets');
    await tap(tester, find.byType(FloatingActionButton));
    expect(title('Yeni talep'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Deneme');
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
    // Geri tuşu diyaloğu kapatır, form ve yazılan metin kalır.
    await back(tester);
    expect(find.text('Değişiklikler kaybolacak'), findsNothing);
    expect(find.text('Deneme'), findsOneWidget);
    await back(tester);
    await tap(tester, find.text('Çık'));
    expect(title('Talepler'), findsOneWidget);
    expect(selectedTab(tester), 2);
    expect(exits, isEmpty);
  });
}
