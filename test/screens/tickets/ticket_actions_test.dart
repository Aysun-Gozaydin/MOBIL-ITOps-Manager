import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/action_bar.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const _detail = '/v1/tickets/12';
const _status = '/v1/tickets/12/status';
const _assign = '/v1/tickets/12/assign';
const _workload = '/v1/tickets/workload';

Map<String, dynamic> _ticket(
  String status, {
  int? assigneeId,
  String? assignee,
  String? note,
  String priority = 'MEDIUM',
}) => ticketDetailJson(
  ticket: ticketItemJson(
    status: status,
    assigneeId: assigneeId,
    assigneeName: assignee,
    priority: priority,
  ),
  resolutionNote: note,
);

void main() {
  Future<AppHarness> open(
    WidgetTester tester,
    String role,
    Map<String, dynamic> detail, {
    Responses responses = const {},
    Size size = const Size(400, 800),
    double textScale = 1,
  }) => openAt(
    tester,
    role,
    '/tickets/12',
    size: size,
    textScale: textScale,
    responses: {_detail: ok(detail), ...responses},
  );

  Finder inBar(String text) =>
      find.descendant(of: find.byType(ActionBar), matching: find.text(text));

  Future<void> openMenu(WidgetTester tester, String action) async {
    await tap(tester, inBar('İşlemler'));
    await tap(tester, find.widgetWithText(ListTile, action));
  }

  group('T10 işlem çubuğu (FR-36, K7)', () {
    const classify = [
      'Önceliği değiştir',
      'Kategoriyi değiştir',
      'Türü değiştir',
    ];
    // docs/modules/tickets.md "İşlem çubuğu" tablosundan elle yazıldı.
    for (final (role, status, assigned, primary, others) in [
      ('IT_STAFF', 'OPEN', false, 'İşleme al', ['Ata', ...classify, 'Kapat']),
      ('ADMIN', 'OPEN', false, 'Ata', [...classify, 'Kapat']),
      for (final role in ['ADMIN', 'IT_STAFF']) ...[
        (
          role,
          'OPEN',
          true,
          'İşleme al',
          ['Atananı değiştir', 'Atamayı kaldır', ...classify, 'Kapat'],
        ),
        (
          role,
          'IN_PROGRESS',
          true,
          'Çöz',
          ['Beklemeye al', 'Atananı değiştir', ...classify, 'Kapat'],
        ),
        (
          role,
          'WAITING',
          true,
          'Devam et',
          ['Atananı değiştir', ...classify, 'Kapat'],
        ),
        (role, 'RESOLVED', true, 'Kapat', classify),
      ],
    ]) {
      testWidgets('$role, $status, ${assigned ? 'atanmış' : 'atanmamış'}', (
        tester,
      ) async {
        await open(
          tester,
          role,
          _ticket(
            status,
            assigneeId: assigned ? 32 : null,
            assignee: assigned ? 'Deniz Kurt' : null,
            note: status == 'RESOLVED' ? 'Tamam' : null,
          ),
        );
        expect(inBar(primary), findsOneWidget);
        await tap(tester, inBar('İşlemler'));
        final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
        expect([for (final t in tiles) (t.title! as Text).data], others);
      });
    }

    testWidgets('kapalı talepte işlem yok, nedeni yazar; EMPLOYEE çubuğu hiç '
        'görmez (R14)', (tester) async {
      await open(tester, 'ADMIN', _ticket('CLOSED', note: 'Bitti'));
      expect(inBar('Kapalı talep değiştirilemez'), findsOneWidget);
      expect(inBar('İşlemler'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await open(tester, 'EMPLOYEE', _ticket('OPEN'));
      expect(find.byType(ActionBar), findsNothing);
    });
  });

  group('T11 durum (FR-36)', () {
    testWidgets('işleme alma ve beklemeye alma açıklama istemez', (
      tester,
    ) async {
      final app = await open(
        tester,
        'IT_STAFF',
        _ticket('OPEN'),
        // Örnek kullanıcının çalışan numarası 34.
        responses: {
          _status: ok(
            _ticket('IN_PROGRESS', assigneeId: 34, assignee: 'Deneme Kişi'),
          ),
        },
      );
      await tap(tester, inBar('İşleme al'));
      expect(app.lastTo(_status).data, {'status': 'IN_PROGRESS'});
      expect(find.text('Kaydedildi'), findsOneWidget);
      expect(inBar('Çöz'), findsOneWidget);

      app.responses[_status] = ok(
        _ticket('WAITING', assigneeId: 34, assignee: 'Deneme Kişi'),
      );
      await openMenu(tester, 'Beklemeye al');
      expect(app.lastTo(_status).data, {'status': 'WAITING'});
      expect(inBar('Devam et'), findsOneWidget);
    });

    testWidgets('başkası işleme almışsa "Kaydedildi" değil kişi yazar (K11)', (
      tester,
    ) async {
      await open(
        tester,
        'IT_STAFF',
        _ticket('OPEN'),
        responses: {
          _status: ok(
            _ticket('IN_PROGRESS', assigneeId: 31, assignee: 'Emre Aksoy'),
          ),
        },
      );
      await tap(tester, inBar('İşleme al'));
      expect(
        find.text('Bu talep Emre Aksoy tarafından işleme alınmış'),
        findsOneWidget,
      );
      expect(find.text('Kaydedildi'), findsNothing);
    });

    testWidgets('başkasına atanmış talebi işleme almak yarış sayılmaz', (
      tester,
    ) async {
      await open(
        tester,
        'IT_STAFF',
        _ticket('OPEN', assigneeId: 31, assignee: 'Emre Aksoy'),
        responses: {
          _status: ok(
            _ticket('IN_PROGRESS', assigneeId: 31, assignee: 'Emre Aksoy'),
          ),
        },
      );
      await tap(tester, inBar('İşleme al'));
      expect(find.text('Kaydedildi'), findsOneWidget);
    });

    testWidgets('çözme: uyarı görünür, açıklamasız gönderilmez (AC-10, '
        'NFR-08)', (tester) async {
      final app = await open(
        tester,
        'IT_STAFF',
        _ticket('IN_PROGRESS', assigneeId: 34, assignee: 'Deneme Kişi'),
        responses: {
          _status: ok(
            _ticket(
              'RESOLVED',
              assigneeId: 34,
              assignee: 'Deneme Kişi',
              note: 'Kablo değişti',
            ),
          ),
        },
      );
      await tap(tester, inBar('Çöz'));
      expect(find.textContaining('yeniden işleme alınamaz'), findsOneWidget);
      final button = find.widgetWithText(FilledButton, 'Talebi çöz');
      final note = find.widgetWithText(TextField, 'Çözüm açıklaması *');
      await tap(tester, button);
      expect(find.text('Çözüm açıklaması zorunludur'), findsOneWidget);
      await tester.enterText(note, 'x' * 901);
      await tap(tester, button);
      expect(find.text('Açıklama en fazla 900 karakter'), findsOneWidget);
      expect(app.requestCount(_status), 0);

      await tester.enterText(note, 'Kablo değişti');
      await tap(tester, button);
      expect(app.lastTo(_status).data, {
        'status': 'RESOLVED',
        'note': 'Kablo değişti',
      });
      expect(find.text('Çözüm'), findsOneWidget);
      expect(inBar('Kapat'), findsOneWidget);
    });

    testWidgets('kapatma: sınır çözüm notundan kalan yere göre (K8)', (
      tester,
    ) async {
      final app = await open(
        tester,
        'ADMIN',
        _ticket(
          'RESOLVED',
          assigneeId: 34,
          assignee: 'Deneme Kişi',
          note: 'x' * 883,
        ),
        responses: {_status: ok(_ticket('CLOSED', note: 'x'))},
      );
      await tap(tester, inBar('Kapat'));
      expect(find.textContaining('yeniden açılamaz'), findsOneWidget);
      expect(find.text('0/100'), findsOneWidget);
      final note = find.widgetWithText(TextField, 'Kapanış açıklaması *');
      final button = find.widgetWithText(FilledButton, 'Talebi kapat');
      await tester.enterText(note, 'y' * 101);
      await tap(tester, button);
      expect(find.text('Açıklama en fazla 100 karakter'), findsOneWidget);
      await tester.enterText(note, 'y' * 100);
      await tap(tester, button);
      expect(app.requestCount(_status), 1);
      expect(inBar('Kapalı talep değiştirilemez'), findsOneWidget);
    });

    testWidgets('ağ hatasında panel açık kalır, yazılan kaybolmaz (K11)', (
      tester,
    ) async {
      final app = await open(
        tester,
        'ADMIN',
        _ticket('OPEN'),
        responses: {_status: networkError},
      );
      await openMenu(tester, 'Kapat');
      final note = find.widgetWithText(TextField, 'Kapanış açıklaması *');
      final button = find.widgetWithText(FilledButton, 'Talebi kapat');
      await tester.enterText(note, 'Mükerrer talep');
      await tap(tester, button);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      app.responses[_status] = ok(_ticket('CLOSED', note: 'Mükerrer talep'));
      await tap(tester, button);
      expect(app.lastTo(_status).data['note'], 'Mükerrer talep');
      expect(find.text('Kaydedildi'), findsOneWidget);
    });

    testWidgets('409: panel kapanır, mesaj diyalogda, talep yenilenir', (
      tester,
    ) async {
      const message =
          'Kapatılmış talep değiştirilemez; talepler yeniden açılmaz';
      final app = await open(
        tester,
        'ADMIN',
        _ticket('OPEN'),
        responses: {_status: failure(409, message)},
      );
      await openMenu(tester, 'Kapat');
      await tester.enterText(
        find.widgetWithText(TextField, 'Kapanış açıklaması *'),
        'Bitti',
      );
      app.responses[_detail] = ok(_ticket('CLOSED', note: 'Önceki'));
      await tap(tester, find.widgetWithText(FilledButton, 'Talebi kapat'));
      expect(find.widgetWithText(AlertDialog, message), findsOneWidget);
      await tap(tester, find.text('Kapat').last);
      expect(inBar('Kapalı talep değiştirilemez'), findsOneWidget);
    });
  });

  group('T12 atama ve sınıflandırma (FR-34, FR-35, K6)', () {
    testWidgets('iş yükü görünür, en az yüklü önerilir, seçilen atanır', (
      tester,
    ) async {
      final app = await open(
        tester,
        'ADMIN',
        _ticket('OPEN'),
        responses: {
          _assign: ok(_ticket('OPEN', assigneeId: 31, assignee: 'Emre Aksoy')),
        },
      );
      await tap(tester, inBar('Ata'));
      expect(find.text('1 işlemdeki talep'), findsOneWidget);
      expect(find.text('4 işlemdeki talep · 2 acil'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Emre Aksoy'),
          matching: find.text('En uygun'),
        ),
        findsOneWidget,
      );
      await tap(tester, find.text('Emre Aksoy'));
      expect(app.lastTo(_assign).data, {'assigneeId': 31});
      expect(inBar('İşleme al'), findsOneWidget);
      expect(find.text('Emre Aksoy'), findsOneWidget);
    });

    testWidgets('şimdiki atanan işaretlidir, yeniden seçilince istek gitmez; '
        'atama kaldırılır', (tester) async {
      final app = await open(
        tester,
        'IT_STAFF',
        _ticket('OPEN', assigneeId: 32, assignee: 'Deniz Kurt'),
        responses: {_assign: ok(_ticket('OPEN'))},
      );
      await openMenu(tester, 'Atananı değiştir');
      final current = find.widgetWithText(ListTile, 'Deniz Kurt');
      expect(tester.widget<ListTile>(current).selected, isTrue);
      await tap(tester, current);
      expect(app.requestCount(_assign), 0);

      await openMenu(tester, 'Atamayı kaldır');
      expect(app.lastTo(_assign).data, {'assigneeId': null});
      expect(find.text('Henüz atanmadı'), findsOneWidget);
    });

    testWidgets('kişi artık aktif değilse ham rol adı değil Türkçe açıklama '
        'çıkar, liste yenilenir', (tester) async {
      final app = await open(
        tester,
        'ADMIN',
        _ticket('OPEN'),
        responses: {
          _assign: failure(
            400,
            'Yalnızca aktif BT personeline (IT_STAFF) atama yapılabilir',
          ),
        },
      );
      await tap(tester, inBar('Ata'));
      app.responses[_workload] = ok([workloadJson().last]);
      await tap(tester, find.text('Emre Aksoy'));
      expect(find.textContaining('IT_STAFF'), findsNothing);
      expect(find.textContaining('artık atama yapılamıyor'), findsOneWidget);
      expect(find.text('Emre Aksoy'), findsNothing);
      expect(find.text('Deniz Kurt'), findsOneWidget);
    });

    testWidgets('personel yoksa ve liste gelmezse (NFR-01)', (tester) async {
      final app = await open(
        tester,
        'ADMIN',
        _ticket('OPEN'),
        responses: {_workload: networkError},
      );
      await tap(tester, inBar('Ata'));
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      app.responses[_workload] = ok(<Object>[]);
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Atanabilecek BT personeli yok'), findsOneWidget);
    });

    testWidgets('öncelik, kategori ve tür: yalnızca değişen alan gider', (
      tester,
    ) async {
      final app = await open(
        tester,
        'IT_STAFF',
        _ticket('OPEN'),
        responses: {
          _detail: () async => await ok(_ticket('OPEN', priority: 'HIGH'))(),
        },
      );
      for (final (action, option, data) in [
        ('Önceliği değiştir', 'Kritik', {'priority': 'CRITICAL'}),
        ('Kategoriyi değiştir', 'Ağ', {'category': 'NETWORK'}),
        ('Türü değiştir', 'İstek', {'ticketType': 'REQUEST'}),
      ]) {
        await openMenu(tester, action);
        await tap(tester, find.widgetWithText(ListTile, option));
        expect(app.lastTo(_detail).method, 'PATCH');
        expect(app.lastTo(_detail).data, data);
      }
      // Aynı değer seçilince istek gitmez.
      final sent = app.requestCount(_detail);
      await openMenu(tester, 'Önceliği değiştir');
      await tap(tester, find.widgetWithText(ListTile, 'Yüksek'));
      expect(app.requestCount(_detail), sent);
    });
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T16 paneller ${size.width.toInt()}×${size.height.toInt()}, '
        '%130 yazı, klavye açık: taşma yok (NFR-05)', (tester) async {
      await open(
        tester,
        'ADMIN',
        _ticket('IN_PROGRESS', assigneeId: 32, assignee: 'Deniz Kurt'),
        size: size,
        textScale: 1.3,
      );
      await tap(tester, inBar('İşlemler'));
      expect(tester.takeException(), isNull);
      await tap(tester, find.widgetWithText(ListTile, 'Atananı değiştir'));
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tap(tester, inBar('Çöz'));
      tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Talebi çöz'),
      );
    });
  }
}
