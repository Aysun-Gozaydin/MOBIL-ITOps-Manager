import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/card_action.dart';
import 'package:itops_mobile/widgets/section_card.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_summaries.dart';
import '../assets/asset_test_helpers.dart';

const _detail = '/v1/assignments/7';
const _acknowledge = '/v1/assignments/7/acknowledge';
const _history = '/v1/assets/1/assignments';
const _roles = ['ADMIN', 'IT_STAFF', 'EMPLOYEE'];

void main() {
  /// Örnek kullanıcının çalışan numarası 34'tür; örnek zimmet de onundur.
  Future<AppHarness> open(
    WidgetTester tester,
    String role, {
    Map<String, dynamic>? detail,
    Responses responses = const {},
    Size size = const Size(400, 800),
    double textScale = 1,
  }) => openAt(
    tester,
    role,
    '/assignments/7',
    size: size,
    textScale: textScale,
    responses: {_detail: ok(detail ?? assignmentJson()), ...responses},
  );

  List<String> flow(WidgetTester tester) => [
    for (final entry
        in tester.widget<AppTimeline>(find.byType(AppTimeline).first).entries)
      entry.title,
  ];

  group('T08 detay (FR-23)', () {
    for (final role in _roles) {
      testWidgets('$role: bölümler; cihaz geçmişi yalnızca yetkiliye', (
        tester,
      ) async {
        final app = await open(tester, role);
        expect(title('Zimmet #7'), findsOneWidget);
        for (final text in [
          'Dell Latitude 5440',
          'A-0001 · Laptop',
          'SN-1',
          'Muhasebe · Uzman',
          'Mehmet Kaya',
          'İyi',
          'Çantasıyla verildi',
          'Bekliyor',
          'Zimmet akışı',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.text('İade'), findsNothing);
        expect(flow(tester), ['Zimmetlendi']);
        final seesHistory = role != 'EMPLOYEE';
        expect(
          find.text('Cihazın zimmet geçmişi'),
          seesHistory ? findsOneWidget : findsNothing,
        );
        expect(app.requestCount(_history), seesHistory ? 1 : 0);
        expect(
          tester.getTopLeft(find.text('Cihaz detayını aç')).dx,
          tester.getTopLeft(find.text('Etiket')).dx,
        );
        await tap(tester, find.text('Cihaz detayını aç'));
        expect(title('A-0001'), findsOneWidget);
      });

      testWidgets('$role: iade edilmiş zimmet; cihaz bağlantısı çalışanda '
          'yok (FR-26)', (tester) async {
        await open(
          tester,
          role,
          detail: assignmentJson(
            acknowledged: true,
            returnType: 'RETURN',
            returnCondition: 'DAMAGED',
            damageDescription: 'Ekran kırık',
            notes: null,
          ),
        );
        for (final text in ['İade', 'Hasarlı', 'Ekran kırık']) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.text('Not'), findsNothing);
        expect(flow(tester), [
          'İade alındı',
          'Teslim onaylandı',
          'Zimmetlendi',
        ]);
        expect(
          find.text('Cihaz detayını aç'),
          role == 'EMPLOYEE' ? findsNothing : findsOneWidget,
        );
        // Ham durum adı hiçbir yerde görünmez (NFR-04).
        expect(find.textContaining('DAMAGED'), findsNothing);
      });
    }

    for (final textScale in [1.0, 1.3]) {
      testWidgets('kart işleminin altındaki boşluk diğer kartlarla aynı, '
          'dokunma alanı 48 dp; %${(textScale * 100).toInt()} yazı (NFR-05)', (
        tester,
      ) async {
        double gapBelow(Finder last) =>
            tester
                .getRect(
                  find.ancestor(of: last, matching: find.byType(SectionCard)),
                )
                .bottom -
            tester.getRect(last).bottom;

        await open(
          tester,
          'IT_STAFF',
          textScale: textScale,
          responses: {_history: networkError},
        );
        for (final label in ['Cihaz detayını aç', 'Tekrar dene']) {
          expect(gapBelow(find.text(label)), AppSizes.lg);
          expect(
            tester.getSize(find.widgetWithText(CardAction, label)).height,
            greaterThanOrEqualTo(48),
          );
        }
      });
    }

    testWidgets('onaylanmadan devredilen zimmette onay adımı yok (FR-27)', (
      tester,
    ) async {
      await open(
        tester,
        'ADMIN',
        detail: assignmentJson(returnType: 'TRANSFER'),
      );
      expect(find.text('Onaylanmadı'), findsOneWidget);
      expect(flow(tester), ['Devredildi', 'Zimmetlendi']);
    });

    testWidgets('cihazın geçmişi: en yeni üstte, açık kayıt işaretli; hatası '
        'yalnızca kendi bölümünde (NFR-01)', (tester) async {
      final app = await open(
        tester,
        'IT_STAFF',
        responses: {_history: networkError},
      );
      expect(find.text('Muhasebe · Uzman'), findsOneWidget);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      app.responses[_history] = ok([
        assignmentJson(id: 9, employeeName: 'Işıl İnce'),
        assignmentJson(returnType: 'RETURN'),
      ]);
      await tap(tester, find.text('Tekrar dene'));
      final entries = tester
          .widget<AppTimeline>(find.byType(AppTimeline).last)
          .entries;
      expect(entries.map((e) => e.title), ['Işıl İnce', 'Deneme Kişi']);
      expect(entries.first.details, ['Teslim bekliyor']);
      expect(entries.last.details, [
        'İade edildi: 26.12.2026',
        'Şu an baktığınız kayıt',
      ]);
    });

    testWidgets('yükleniyor, ağ hatası ve "Tekrar dene" (NFR-01)', (
      tester,
    ) async {
      final pending = Completer<ResponseBody>();
      final app = await openAt(
        tester,
        'ADMIN',
        '/assignments/7',
        responses: {_detail: () => pending.future},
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
      app.responses[_detail] = ok(assignmentJson());
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Dell Latitude 5440'), findsOneWidget);
    });

    for (final (status, message) in [
      (403, AppErrorMessages.forbidden),
      (404, AppErrorMessages.notFound),
    ]) {
      testWidgets('$status: mesaj ve "Geri dön" (NFR-04)', (tester) async {
        await open(
          tester,
          'EMPLOYEE',
          responses: {_detail: failure(status, 'ham mesaj')},
        );
        expect(find.text(message), findsOneWidget);
        expect(find.text('Teslim aldım'), findsNothing);
        await tap(tester, find.text('Geri dön'));
        expect(title('Zimmetlerim'), findsOneWidget);
      });
    }
  });

  group('T09 T10 teslim onayı (FR-25, NFR-08)', () {
    final button = find.widgetWithText(FilledButton, 'Teslim aldım');
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: button,
    );

    for (final role in _roles) {
      testWidgets('$role yalnızca kendi bekleyen zimmetinde görür', (
        tester,
      ) async {
        await open(tester, role);
        expect(button, findsOneWidget);
        for (final other in [
          // 12, örnek kullanıcının kullanıcı numarasıdır; çalışan numarası değildir.
          if (role != 'EMPLOYEE') assignmentJson(employeeId: 12),
          assignmentJson(acknowledged: true),
          assignmentJson(returnType: 'RETURN'),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await open(tester, role, detail: other);
          expect(button, findsNothing);
        }
      });
    }

    testWidgets('işlem çubuğu tablosu (FR-26, FR-27, K8, K9)', (tester) async {
      const closed = 'Kapanan zimmet değiştirilemez';
      const locked = 'Bakımdaki cihaz devredilemez';
      const all = [
        'Teslim aldım', 'İşlemler', 'İade al', 'Devret', closed, locked, //
      ];
      final mine = assignmentJson();
      final others = assignmentJson(employeeId: 12);
      for (final (role, detail, shown) in [
        ('IT_STAFF', mine, ['Teslim aldım', 'İşlemler']),
        ('ADMIN', others, ['İade al', 'Devret']),
        ('IT_STAFF', assignmentJson(acknowledged: true), ['İade al', 'Devret']),
        (
          'ADMIN',
          {...others, 'assetStatus': 'IN_MAINTENANCE'},
          ['İade al', locked],
        ),
        ('IT_STAFF', assignmentJson(returnType: 'RETURN'), [closed]),
        ('ADMIN', assignmentJson(returnType: 'TRANSFER'), [closed]),
        ('EMPLOYEE', mine, ['Teslim aldım']),
        (
          'EMPLOYEE',
          {...mine, 'assetStatus': 'IN_MAINTENANCE'},
          ['Teslim aldım'],
        ),
        ('EMPLOYEE', assignmentJson(acknowledged: true), <String>[]),
        ('EMPLOYEE', assignmentJson(returnType: 'RETURN'), <String>[]),
      ]) {
        await open(tester, role, detail: detail);
        expect(
          [
            for (final text in all)
              if (find.text(text).evaluate().isNotEmpty) text,
          ],
          shown,
          reason: '$role $detail',
        );
        await tester.pumpWidget(const SizedBox());
      }
      await open(tester, 'IT_STAFF', detail: mine);
      await tap(tester, find.text('İşlemler'));
      expect(find.widgetWithText(ListTile, 'İade al'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Devret'), findsOneWidget);
    });

    testWidgets('"Vazgeç" istek göndermez, "Teslim aldım" bir istek gönderir '
        've cevabı gösterir', (tester) async {
      final app = await open(
        tester,
        'EMPLOYEE',
        responses: {_acknowledge: ok(assignmentJson(acknowledged: true))},
      );
      await tap(tester, button);
      expect(find.text('Cihazı teslim aldınız mı?'), findsOneWidget);
      // Hangi cihaz olduğu ve geri dönüşü olmadığı onaydan önce okunur.
      expect(
        find.text(
          'Dell Latitude 5440 (A-0001) cihazını aldığınızı onaylıyorsunuz. '
          'Onay geri alınamaz.',
        ),
        findsOneWidget,
      );
      await tap(tester, find.text('Vazgeç'));
      expect(app.requestCount(_acknowledge), 0);

      final detailRequests = app.requestCount(_detail);
      await tap(tester, button);
      await tap(tester, confirm);
      expect(app.requestCount(_acknowledge), 1);
      // Güncel kayıt cevapta geldi, detay yeniden istenmez.
      expect(app.requestCount(_detail), detailRequests);
      expect(find.text('Teslim onaylandı'), findsWidgets);
      expect(find.text('Teslim alındı'), findsOneWidget);
      expect(button, findsNothing);
      expect(flow(tester), ['Teslim onaylandı', 'Zimmetlendi']);
    });

    testWidgets('istek sürerken düğme kilitli', (tester) async {
      final pending = Completer<ResponseBody>();
      final app = await open(
        tester,
        'EMPLOYEE',
        responses: {_acknowledge: () => pending.future},
      );
      await tap(tester, button);
      await tap(tester, confirm);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(app.requestCount(_acknowledge), 1);
      pending.complete(jsonResponse(assignmentJson(acknowledged: true), 200));
      await tester.pumpAndSettle();
      expect(button, findsNothing);
    });

    testWidgets('409: bu sırada iade alınmış; mesajdan sonra detay yenilenir', (
      tester,
    ) async {
      const message = 'İade edilmiş zimmet onaylanamaz';
      final app = await open(
        tester,
        'EMPLOYEE',
        responses: {_acknowledge: failure(409, message)},
      );
      await tap(tester, button);
      app.responses[_detail] = ok(assignmentJson(returnType: 'RETURN'));
      await tap(tester, confirm);
      expect(find.text(message), findsOneWidget);
      await tap(tester, find.text('Kapat'));
      expect(find.text('İade alındı'), findsOneWidget);
      expect(button, findsNothing);
    });

    testWidgets('ağ hatası: mesaj, düğme yeniden açılır', (tester) async {
      await open(tester, 'EMPLOYEE', responses: {_acknowledge: networkError});
      await tap(tester, button);
      await tap(tester, confirm);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    });

    testWidgets('T15 onaydan sonra liste ve ana sayfa kendiliğinden yenilenir, '
        'uyarı kalkar (FR-12)', (tester) async {
      final app = await openAt(
        tester,
        'EMPLOYEE',
        '/home',
        responses: {
          '/v1/reports/me': ok(mySummaryJson(pending: 1)),
          _acknowledge: ok(assignmentJson(acknowledged: true)),
        },
      );
      await tap(tester, find.text('1 cihaz teslim onayınızı bekliyor'));
      await tap(tester, find.text('Dell Latitude 5440'));
      app.responses['/v1/reports/me'] = ok(mySummaryJson(pending: 0));
      app.responses['/v1/assignments/my'] = ok([
        assignmentJson(acknowledged: true),
      ]);
      await tap(tester, button);
      await tap(tester, confirm);
      await tap(tester, find.byTooltip('Geri'));
      // Liste hâlâ "Onay bekleyen" filtresindedir.
      expect(find.text('Bu durumda zimmetiniz yok'), findsOneWidget);
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Ana sayfa'), findsOneWidget);
      expect(find.textContaining('teslim onayınızı'), findsNothing);
    });
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T17 detay ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await open(
        tester,
        'IT_STAFF',
        size: size,
        textScale: 1.3,
        detail: {
          ...assignmentJson(
            employeeName: 'Abdurrahman Karamustafaoğlu',
            notes: 'Uzun bir not ' * 15,
          ),
          'brand': 'Hewlett Packard Enterprise',
          'model': 'ProLiant MicroServer Gen10 Plus',
        },
      );
      expect(tester.takeException(), isNull);
      final person = tester.getTopLeft(find.text('Kişi'));
      final flowTitle = tester.getTopLeft(find.text('Zimmet akışı'));
      expect(
        flowTitle.dx,
        size.width >= 600 ? greaterThan(person.dx) : person.dx,
      );
    });
  }
}
