import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const _detail = '/v1/tickets/12';
const _comments = '/v1/tickets/12/comments';
const _comment = '/v1/tickets/12/comments/1';

void main() {
  /// Örnek kullanıcının çalışan numarası 34'tür.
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
    '/tickets/12',
    size: size,
    textScale: textScale,
    responses: {_detail: ok(detail ?? ticketDetailJson()), ...responses},
  );

  Finder send() => find.byTooltip('Yorumu gönder');
  Finder trash() => find.byTooltip('Yorumu sil');

  group('T09 detay (FR-31)', () {
    for (final role in ['ADMIN', 'IT_STAFF', 'EMPLOYEE']) {
      testWidgets(
        '$role: bütün bölümler; cihaz bağlantısı yalnızca yetkiliye',
        (tester) async {
          await open(tester, role);
          expect(title('Talep #12'), findsOneWidget);
          for (final text in [
            'Laptop ekranı titriyor',
            '#12 · Donanım · Arıza / sorun',
            'Açık',
            'Orta',
            'Ekran zaman zaman titriyor.',
            'Ayşe Çelik (Muhasebe)',
            'Henüz atanmadı',
            'A-0001',
            'Yorumlar (1)',
            'Sabahları daha sık oluyor.',
            'Durum geçmişi',
            'Talep açıldı',
          ]) {
            expect(find.text(text), findsOneWidget, reason: text);
          }
          expect(find.text('Çözüm'), findsNothing);
          await tester.ensureVisible(find.text('A-0001'));
          await tester.pumpAndSettle();
          await tester.tapAt(tester.getCenter(find.text('A-0001')));
          await tester.pumpAndSettle();
          expect(
            title('A-0001'),
            role == 'EMPLOYEE' ? findsNothing : findsOneWidget,
          );
        },
      );
    }

    testWidgets('"Cihaz" satırı diğerleriyle aynı aralıkta, dokunma alanı 48 dp '
        '(NFR-10)', (tester) async {
      // Testin yazı tipi geniştir; tarih tek satıra sığsın diye geniş telefon.
      await open(tester, 'ADMIN', size: const Size(599, 800));
      final tops = [
        for (final label in ['Açan', 'Atanan', 'Açılış', 'Cihaz'])
          tester.getTopLeft(find.text(label)).dy,
      ];
      expect(tops[3] - tops[2], closeTo(tops[2] - tops[1], 0.5));
      final semantics = tester.ensureSemantics();
      final link = find.bySemanticsLabel('A-0001 cihazını aç');
      expect(tester.getSize(link).height, 48);
      semantics.dispose();
    });

    testWidgets('çözüm, süresi ve en yeni üstte durum geçmişi (K4)', (
      tester,
    ) async {
      await open(
        tester,
        'EMPLOYEE',
        detail: ticketDetailJson(
          ticket: ticketItemJson(
            status: 'RESOLVED',
            assigneeId: 32,
            assigneeName: 'Deniz Kurt',
          ),
          description: null,
          resolutionNote: 'Kablo değişti',
          resolutionMinutes: 1800,
          comments: [],
          history: [
            historyJson(null, 'OPEN'),
            historyJson('OPEN', 'IN_PROGRESS', by: 'Deniz Kurt'),
            historyJson('IN_PROGRESS', 'RESOLVED', by: 'Deniz Kurt'),
          ],
        ),
      );
      expect(find.text('Açıklama yazılmamış'), findsOneWidget);
      expect(find.text('Kablo değişti'), findsOneWidget);
      expect(find.text('1 gün 6 saat'), findsOneWidget);
      expect(find.text('Henüz yorum yok'), findsOneWidget);
      final entries = tester
          .widget<AppTimeline>(find.byType(AppTimeline))
          .entries;
      expect(entries.map((e) => e.title), [
        'İşlemde → Çözüldü',
        'Açık → İşlemde',
        'Talep açıldı',
      ]);
    });

    testWidgets('yükleniyor, ağ hatası ve "Tekrar dene" (NFR-01)', (
      tester,
    ) async {
      final pending = Completer<ResponseBody>();
      final app = await openAt(
        tester,
        'ADMIN',
        '/tickets/12',
        responses: {_detail: () => pending.future},
        settle: false,
      );
      expect(find.byType(AppSkeleton), findsOneWidget);
      app.responses[_detail] = ok(ticketDetailJson());
      pending.completeError(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Açıklama'), findsOneWidget);
    });

    testWidgets('başkasının talebi 403, olmayan talep 404: "Geri dön" listeye '
        'götürür (AC-07, R14)', (tester) async {
      for (final (role, status, message) in [
        ('EMPLOYEE', 403, AppErrorMessages.forbidden),
        ('ADMIN', 404, AppErrorMessages.notFound),
      ]) {
        await open(
          tester,
          role,
          responses: {_detail: failure(status, 'Yalnızca kendi')},
        );
        expect(find.text(message), findsOneWidget);
        expect(find.text('Açıklama'), findsNothing);
        await tap(tester, find.text('Geri dön'));
        expect(
          title(role == 'ADMIN' ? 'Talepler' : 'Taleplerim'),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('listeden açılır: ikon kutusu yükleme sırasında da hedefte, '
        'geri listeye döner (R06, K15)', (tester) async {
      final app = await openAt(tester, 'IT_STAFF', '/tickets');
      app.responses[_detail] = () => Future<ResponseBody>.delayed(
        const Duration(seconds: 1),
        ok(ticketDetailJson()),
      );
      await tester.tap(find.text('Laptop ekranı titriyor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.byWidgetPredicate((w) => w is Hero && w.tag == 'tickets-12'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Talepler'), findsOneWidget);
      expect(app.requestCount('/v1/tickets'), 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('T13 yorum yazma (FR-32)', () {
    testWidgets('boş gönderilmez; yazılan görünür ve alan temizlenir', (
      tester,
    ) async {
      final app = await open(tester, 'EMPLOYEE');
      await tap(tester, send());
      expect(find.text('Yorum boş olamaz'), findsOneWidget);
      expect(app.requestCount(_comments), 0);

      app.responses[_comments] = () async => jsonResponse(
        ticketDetailJson(
          comments: [
            commentJson(),
            commentJson(id: 2, authorId: 34, body: 'Bugün de oldu'),
          ],
        ),
        201,
      );
      await tester.enterText(find.byType(TextField), ' Bugün de oldu ');
      await tap(tester, send());
      expect(app.lastTo(_comments).data, {'body': 'Bugün de oldu'});
      expect(find.text('Yorumlar (2)'), findsOneWidget);
      expect(find.text('Bugün de oldu'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
    });

    testWidgets('ağ hatasında metin kalır, talep yenilenir (K11)', (
      tester,
    ) async {
      final app = await open(
        tester,
        'IT_STAFF',
        responses: {_comments: networkError},
      );
      await tester.enterText(find.byType(TextField), 'Bakıyorum');
      await tap(tester, send());
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(find.text('Bakıyorum'), findsOneWidget);
      expect(app.requestCount(_detail), 2);
    });

    testWidgets('gönderirken ikinci dokunuş istek göndermez', (tester) async {
      final pending = Completer<ResponseBody>();
      final app = await open(
        tester,
        'EMPLOYEE',
        responses: {_comments: () => pending.future},
      );
      await tester.enterText(find.byType(TextField), 'Merhaba');
      await tester.ensureVisible(send());
      await tester.pumpAndSettle();
      await tester.tap(send());
      await tester.pump();
      await tester.tap(send());
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.requestCount(_comments), 1);
      pending.complete(await ok(ticketDetailJson())());
      await tester.pumpAndSettle();
    });

    testWidgets('talep bu sırada kapanmışsa diyalog çıkar, alan kalkar', (
      tester,
    ) async {
      const message = 'Kapatılmış talebe yorum eklenemez';
      final app = await open(
        tester,
        'EMPLOYEE',
        responses: {_comments: failure(409, message)},
      );
      await tester.enterText(find.byType(TextField), 'Merhaba');
      app.responses[_detail] = ok(
        ticketDetailJson(ticket: ticketItemJson(status: 'CLOSED')),
      );
      await tap(tester, send());
      expect(find.widgetWithText(AlertDialog, message), findsOneWidget);
      await tap(tester, find.text('Kapat'));
      expect(find.text('Kapalı talebe yorum yazılamaz'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('T13 yorum silme (FR-33, AC-11)', () {
    final mixed = [
      commentJson(),
      commentJson(id: 2, authorId: 34, author: 'Deneme Kişi', body: 'Benim'),
    ];

    testWidgets('çalışan ve BT yalnızca kendi yorumunda, ADMIN hepsinde çöp '
        'kutusu görür', (tester) async {
      for (final (role, count) in [
        ('EMPLOYEE', 1),
        ('IT_STAFF', 1),
        ('ADMIN', 2),
      ]) {
        await open(tester, role, detail: ticketDetailJson(comments: mixed));
        expect(trash(), findsNWidgets(count), reason: role);
        await tester.pumpWidget(const SizedBox());
      }
      await open(
        tester,
        'ADMIN',
        detail: ticketDetailJson(
          ticket: ticketItemJson(status: 'CLOSED'),
          comments: mixed,
        ),
      );
      expect(trash(), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('"Vazgeç" istek göndermez, onay siler ve talebi yeniler '
        '(NFR-08)', (tester) async {
      final app = await open(
        tester,
        'ADMIN',
        responses: {_comment: () async => ResponseBody.fromString('', 204)},
      );
      await tap(tester, trash());
      expect(find.text('Yorum silinsin mi?'), findsOneWidget);
      await tap(tester, find.text('Vazgeç'));
      expect(app.requestCount(_comment), 0);

      await tap(tester, trash());
      app.responses[_detail] = ok(ticketDetailJson(comments: []));
      await tap(tester, find.text('Sil'));
      expect(app.lastTo(_comment).method, 'DELETE');
      expect(find.text('Henüz yorum yok'), findsOneWidget);
      expect(find.text('Yorum silindi'), findsOneWidget);
    });

    testWidgets('başkası silmişse 404: mesaj ve güncel yorumlar', (
      tester,
    ) async {
      final app = await open(
        tester,
        'ADMIN',
        responses: {_comment: failure(404, 'Yorum bulunamadı: 1')},
      );
      await tap(tester, trash());
      app.responses[_detail] = ok(ticketDetailJson(comments: []));
      await tap(tester, find.text('Sil'));
      expect(find.text(AppErrorMessages.notFound), findsOneWidget);
      expect(find.text('Henüz yorum yok'), findsOneWidget);
    });
  });

  for (final (size, columns) in const [
    (Size(360, 640), 1),
    (Size(640, 360), 2),
    (Size(800, 1000), 2),
  ]) {
    testWidgets('T16 detay ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: $columns sütun, taşma yok (NFR-05)', (tester) async {
      await open(
        tester,
        'ADMIN',
        size: size,
        textScale: 1.3,
        detail: ticketDetailJson(
          ticket: ticketItemJson(
            title: 'Muhasebe katındaki ortak yazıcı kâğıt sıkıştırıyor',
            priority: 'CRITICAL',
            status: 'RESOLVED',
          ),
          resolutionNote: 'Merdane değişti',
          resolutionMinutes: 3065,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Bilgiler')).dx >
            tester.getTopLeft(find.text('Açıklama')).dx,
        columns == 2,
      );
    });
  }

  testWidgets('T16 klavye açılınca yorum alanı görünür kalır (NFR-05)', (
    tester,
  ) async {
    await open(tester, 'EMPLOYEE', size: const Size(360, 640));
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(field).dy, lessThanOrEqualTo(360));
    expect(tester.takeException(), isNull);
  });
}
