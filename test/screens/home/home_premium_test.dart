import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/core/app_menu.dart';
import 'package:itops_mobile/models/dashboard_summary.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/screens/home/home_content.dart';
import 'package:itops_mobile/widgets/quick_actions.dart';
import 'package:itops_mobile/widgets/app_search_bar.dart';
import 'package:itops_mobile/widgets/sparkline.dart';
import 'package:itops_mobile/widgets/stat_card.dart';
import 'package:itops_mobile/widgets/titleless_page.dart';

import '../../fakes/fake_code_reader.dart';
import '../../fakes/fake_http_adapter.dart';
import '../../fakes/sample_summaries.dart';
import '../assets/asset_test_helpers.dart';

/// docs/modules/design-system.md "Premium eki" P1, P2, P4, P5 (T25 - T28).
void main() {
  bool isFocused(WidgetTester tester, Finder field) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .focusNode
      .hasFocus;

  group('T25 FR-72 arama çubuğu (K23, AC-29)', () {
    for (final role in ['ADMIN', 'IT_STAFF']) {
      testWidgets('$role: cihaz listesi, arama kutusu odaklı', (tester) async {
        final app = await openAt(tester, role, '/home');
        // İki kez: ilkinde liste kurulur, ikincisinde sekme zaten açıktır.
        for (var i = 0; i < 2; i++) {
          await tap(tester, find.text('Cihaz veya etiket ara…'));
          expect(title('Cihazlar'), findsOneWidget);
          expect(isFocused(tester, find.byType(TextField)), isTrue);
          await tester.enterText(find.byType(TextField), 'dell');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          expect(app.lastTo('/v1/assets').queryParameters['q'], 'dell');
          await tap(
            tester,
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text('Ana sayfa'),
            ),
          );
        }
      });
    }

    testWidgets('kartla açılan liste odaklanmaz', (tester) async {
      await openAt(tester, 'ADMIN', '/home');
      await tap(tester, find.widgetWithText(StatCard, 'Müsait'));
      expect(isFocused(tester, find.byType(TextField)), isFalse);
    });

    testWidgets('EMPLOYEE: kodu elle yazma alanı odaklı, yetkisiz uç yok', (
      tester,
    ) async {
      final app = await openAt(tester, 'EMPLOYEE', '/home');
      await tap(tester, find.text('Cihaz etiketi ara…'));
      expect(title('QR / barkod okut'), findsOneWidget);
      expect(isFocused(tester, find.byType(TextFormField)), isTrue);
      expect(app.requests, isNot(contains('/v1/assets')));
      // Kamera izni ancak kullanıcı kamerayı isteyince sorulur (emülatörde bulundu).
      expect(find.byType(FakeCodeReader), findsNothing);
      await tester.enterText(find.byType(TextFormField), 'yok-1');
      await tap(tester, find.text('Cihazı bul'));
      expect(find.textContaining('bu kod yok'), findsOneWidget);
      await tap(tester, find.text('Yeniden okut'));
      expect(find.byType(FakeCodeReader), findsNothing);
      await tap(tester, find.text('Kamerayla okut'));
      expect(find.byType(FakeCodeReader), findsOneWidget);
    });

    for (final role in ['ADMIN', 'IT_STAFF', 'EMPLOYEE']) {
      testWidgets('$role: QR simgesi okutmayı açar', (tester) async {
        await openAt(tester, role, '/home');
        await tap(
          tester,
          find.descendant(
            of: find.byType(AppSearchBar),
            matching: find.byTooltip('QR / barkod okut'),
          ),
        );
        expect(title('QR / barkod okut'), findsOneWidget);
        expect(isFocused(tester, find.byType(TextFormField)), isFalse);
      });
    }
  });

  group('T26 FR-73 selamlama ve özet (K24)', () {
    test('saat sınırları', () {
      const expected = {
        (4, 59): 'İyi akşamlar',
        (5, 0): 'Günaydın',
        (11, 59): 'Günaydın',
        (12, 0): 'İyi günler',
        (17, 59): 'İyi günler',
        (18, 0): 'İyi akşamlar',
        (0, 0): 'İyi akşamlar',
      };
      expected.forEach((time, text) {
        final now = DateTime(2026, 12, 26, time.$1, time.$2);
        expect(greetingFor(now), text, reason: '$time');
      });
    });

    test('iki sayı da 0 ise bekleyen iş yok', () {
      final zeros = OrgSummary.fromJson(
        orgSummaryJson().map((key, _) => MapEntry(key, 0)),
      );
      for (final role in [UserRole.admin, UserRole.itStaff]) {
        expect(summaryLine(role, organization: zeros), 'Bekleyen iş yok');
      }
      expect(
        summaryLine(
          UserRole.employee,
          mine: MySummary.fromJson(mySummaryJson(assets: 0, open: 0)),
        ),
        'Kayıtlı cihaz veya açık talep yok',
      );
      expect(summaryLine(UserRole.admin), isNull);
    });

    const lines = {
      'ADMIN': '24 açık talep · 2 geciken bakım',
      'IT_STAFF': '7 acil talep · 5 atanmamış talep',
      'EMPLOYEE': '3 cihaz · 1 açık talep',
    };
    lines.forEach((role, line) {
      testWidgets('$role gelen sayıları ve tarihi görür', (tester) async {
        await openAt(tester, role, '/home');
        expect(find.text('Günaydın, Deneme'), findsOneWidget);
        expect(find.textContaining('26 Aralık 2026 Cumartesi'), findsOneWidget);
        expect(find.text(line), findsOneWidget);
      });
    });

    testWidgets('yüklenirken ve hatada özet yazılmaz, selamlama kalır', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      final app = await openAt(
        tester,
        'ADMIN',
        '/home',
        responses: {
          '/v1/reports/overview': ok({'summary': null}),
        },
      );
      expect(find.text('Günaydın, Deneme'), findsOneWidget);
      expect(find.textContaining('açık talep ·'), findsNothing);
      expect(find.text('Bekleyen iş yok'), findsNothing);

      app.responses['/v1/reports/overview'] = () => answer.future;
      await tester.ensureVisible(find.text('Tekrar dene'));
      await tester.tap(find.text('Tekrar dene'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('açık talep ·'), findsNothing);
      answer.complete(jsonResponse(overviewJson(), 200));
      await tester.pumpAndSettle();
      expect(find.text('24 açık talep · 2 geciken bakım'), findsOneWidget);
    });
  });

  group('T27 FR-74 hızlı işlemler (K25)', () {
    for (final role in ['ADMIN', 'IT_STAFF']) {
      testWidgets('$role yalnızca yapılmış işlemleri görür', (tester) async {
        await openAt(tester, role, '/home');
        final strip = tester.widget<QuickActions>(find.byType(QuickActions));
        expect(
          [for (final a in strip.actions) a.label],
          ['QR okut', 'Cihaz ekle', 'Talep aç', 'Zimmetle', 'Bakım planla'],
        );
        await tap(tester, find.text('Bakım planla'));
        expect(title('Bakım planla'), findsOneWidget);
        await tap(tester, find.byTooltip('Geri'));
        await tap(tester, find.text('Zimmetle'));
        expect(title('Yeni zimmet'), findsOneWidget);
        await tap(tester, find.byTooltip('Geri'));
        await tap(tester, find.text('Cihaz ekle'));
        expect(title('Cihaz ekle'), findsOneWidget);
        await tap(tester, find.byTooltip('Geri'));
        await tap(tester, find.text('QR okut'));
        expect(title('QR / barkod okut'), findsOneWidget);
      });
    }

    testWidgets('EMPLOYEE yalnızca okutma ve talep açmayı görür', (
      tester,
    ) async {
      await openAt(tester, 'EMPLOYEE', '/home');
      final strip = tester.widget<QuickActions>(find.byType(QuickActions));
      expect([for (final a in strip.actions) a.label], ['QR okut', 'Talep aç']);
      await tap(tester, find.text('Talep aç'));
      expect(title('Yeni talep'), findsOneWidget);
    });
  });

  testWidgets('T28 "Tümünü gör ›" yalnızca yapılmış listede (K26)', (
    tester,
  ) async {
    await openAt(tester, 'ADMIN', '/home');
    expect(sectionsWithList.map((s) => s.route), [
      '/assets',
      '/tickets',
      '/assignments',
      '/maintenance',
    ]);
    final links = find.text('Tümünü gör ›');
    expect(links, findsNWidgets(4));
    for (final (index, section) in [
      'Cihazlar',
      'Zimmetler',
      'Talepler',
      'Bakımlar',
    ].indexed) {
      expect(
        tester
            .getSize(find.widgetWithText(TextButton, 'Tümünü gör ›').at(index))
            .height,
        greaterThanOrEqualTo(48),
      );
      await tap(tester, links.at(index));
      expect(title(section), findsOneWidget);
      // Zimmet ve bakım alt menüde değildir, ana sayfanın üstünde açılır.
      await tap(
        tester,
        const {'Zimmetler', 'Bakımlar'}.contains(section)
            ? find.byTooltip('Geri')
            : find.descendant(
                of: find.byType(NavigationBar),
                matching: find.text('Ana sayfa'),
              ),
      );
    }
  });

  testWidgets('T28 kartın tamamı listeyi filtresiyle açar, okuyucu işlemi '
      'söyler (K29)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/home');
    final semantics = tester.ensureSemantics();
    final card = find.widgetWithText(StatCard, 'Arızalı');
    expect(
      tester.getSemantics(card),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(card).label,
      allOf(contains('6'), contains('Arızalı cihazların listesini aç')),
    );
    semantics.dispose();
    await tap(
      tester,
      find.descendant(of: card, matching: find.byIcon(AppIcons.chevronRight)),
    );
    expect(app.lastTo('/v1/assets').queryParameters['status'], 'FAULTY');
    expect(find.text('Durum: Arızalı'), findsOneWidget);
  });

  testWidgets('T28 durum kartları etiketle aynı tonda, toplam modül renginde '
      '(K30)', (tester) async {
    await openAt(tester, 'ADMIN', '/home');
    StatusTone? tone(String name) =>
        tester.widget<StatCard>(find.widgetWithText(StatCard, name)).tone;
    expect(
      {
        for (final name in [
          'Toplam cihaz',
          'Müsait',
          'Zimmetli',
          'Bakımda',
          'Arızalı',
        ])
          name: tone(name),
      },
      {
        'Toplam cihaz': null,
        'Müsait': StatusTone.positive,
        'Zimmetli': StatusTone.active,
        'Bakımda': StatusTone.warning,
        'Arızalı': StatusTone.danger,
      },
    );
    // Başlık çubuğu yok, sayfa adını okuyucu yine duyar (K31).
    final semantics = tester.ensureSemantics();
    expect(find.byType(AppBar), findsNothing);
    expect(
      tester.getSemantics(
        find
            .descendant(
              of: find.byType(TitlelessPage),
              matching: find.byType(SafeArea),
            )
            .first,
      ),
      isSemantics(label: 'Ana sayfa', namesRoute: true),
    );
    semantics.dispose();
  });

  group('T19 FR-76 mini grafik (K17, AC-31)', () {
    testWidgets('yalnızca "Açık talep" kartında, gelen sayılarla', (
      tester,
    ) async {
      await openAt(tester, 'IT_STAFF', '/home');
      final chart = tester.widget<Sparkline>(find.byType(Sparkline));
      expect(chart.values, [6, 9, 7, 12, 10, 4]);
      expect(
        find.ancestor(
          of: find.byType(Sparkline),
          matching: find.widgetWithText(StatCard, 'Açık talep'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('seri gelmezse grafik yok, sayı durur', (tester) async {
      await openAt(
        tester,
        'ADMIN',
        '/home',
        responses: {
          '/v1/reports/overview': ok({'summary': orgSummaryJson()}),
        },
      );
      expect(find.byType(Sparkline), findsNothing);
      expect(find.widgetWithText(StatCard, 'Açık talep'), findsOneWidget);
    });

    testWidgets('EMPLOYEE\'de grafik yok', (tester) async {
      await openAt(tester, 'EMPLOYEE', '/home');
      expect(find.byType(Sparkline), findsNothing);
    });
  });
}
