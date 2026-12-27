import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/section_card.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_assignments.dart';
import '../assets/asset_test_helpers.dart';

const _assignments = '/v1/assignments';
const _return = '/v1/assignments/7/return';
const _transfer = '/v1/assignments/7/transfer';
const _assets = '/v1/assets';
const _employees = '/v1/employees';

Map<String, dynamic> _available({
  int id = 1,
  String tag = 'A-0001',
  bool isShared = false,
  String condition = 'FAIR',
}) => {
  ...assetListItemJson(id: id, tag: tag, status: 'AVAILABLE'),
  'physicalCondition': condition,
  'holderEmployeeId': null,
  'holderName': null,
  if (isShared) ...{'departmentId': 3, 'departmentName': 'Muhasebe'},
};

final _people = [
  employeeJson(),
  employeeJson(id: 40, firstName: 'Işık', lastName: 'Ünal', department: 'İK'),
  employeeJson(id: 41, firstName: 'Can', lastName: 'Er', jobTitle: null),
];

Finder _button(String label) => find.widgetWithText(FilledButton, label);
Finder _condition(String label) => find.widgetWithText(ChoiceChip, label);
Finder _row(String text) => find.widgetWithText(ListTile, text);
Finder _field(String label) => find.widgetWithText(TextFormField, label);

/// Gönderilen değiştirme istekleri.
List<RequestOptions> _posts(AppHarness app) => [
  for (final r in app.sent)
    if (r.method == 'POST') r,
];

void main() {
  Future<AppHarness> open(
    WidgetTester tester,
    String location, {
    Responses responses = const {},
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    'IT_STAFF',
    location,
    size: size,
    textScale: textScale,
    responses: {
      _assets: ok(
        pageJson([
          _available(),
          _available(id: 2, tag: 'A-0002', isShared: true),
        ], total: 2),
      ),
      _employees: ok(_people),
      ...responses,
    },
  );

  Future<void> pick(WidgetTester tester, String field, String row) async {
    await tap(tester, find.text('$field *'));
    await tap(tester, _row(row));
  }

  Future<void> fillAssign(WidgetTester tester) async {
    await pick(tester, 'Cihaz', 'A-0001 · Dizüstü Bilgisayar');
    await pick(tester, 'Çalışan', 'Işık Ünal');
  }

  group('T11 zimmetle (FR-24, K4)', () {
    testWidgets('boş form alan hatası verir, istek gitmez (NFR-03)', (
      tester,
    ) async {
      final app = await open(tester, '/assignments/new');
      expect(title('Yeni zimmet'), findsOneWidget);
      await tap(tester, _button('Zimmetle'));
      expect(find.text('Cihaz zorunludur'), findsOneWidget);
      expect(find.text('Çalışan zorunludur'), findsOneWidget);
      expect(_posts(app), isEmpty);
      // Seçim yapılınca o alanın hatası kalkar.
      await pick(tester, 'Çalışan', 'Işık Ünal');
      expect(find.text('Çalışan zorunludur'), findsNothing);
      await tester.enterText(_field('Not'), 'x' * 256);
      await tap(tester, _button('Zimmetle'));
      expect(find.text('Not en fazla 255 karakter'), findsOneWidget);
    });

    testWidgets('yalnızca müsait cihazlar istenir, ortak cihaz pasiftir; '
        'fiziksel durum cihazdan gelir; yeni zimmetin detayı açılır', (
      tester,
    ) async {
      final app = await open(tester, '/assignments/new');
      await tap(tester, find.text('Cihaz *'));
      expect(app.lastTo(_assets).queryParameters, {
        'page': 0,
        'size': 100,
        'status': 'AVAILABLE',
      });
      final shared = find.textContaining('Ortak kullanımda, zimmetlenemez');
      await tap(tester, shared);
      expect(find.text('Müsait cihaz seç'), findsOneWidget);
      await tap(tester, _row('A-0001 · Dizüstü Bilgisayar'));
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      expect(tester.widget<ChoiceChip>(_condition('Orta')).selected, isTrue);

      await pick(tester, 'Çalışan', 'Işık Ünal');
      await tester.enterText(_field('Not'), '  Çantasıyla ');
      app.responses[_assignments] = () async => jsonResponse(
        assignmentJson(employeeId: 40, employeeName: 'Işık Ünal'),
        201,
      );
      await tap(tester, _button('Zimmetle'));
      expect(_posts(app).single.path, _assignments);
      expect(_posts(app).single.data, {
        'assetId': 1,
        'employeeId': 40,
        'deliveryCondition': 'FAIR',
        'notes': 'Çantasıyla',
      });
      expect(title('Zimmet #7'), findsOneWidget);
      expect(find.text('Zimmet oluşturuldu: A-0001'), findsOneWidget);
    });

    testWidgets('çalışan araması telefonda, Türkçe harf farkı gözetmeden; '
        'liste bir kez istenir', (tester) async {
      final app = await open(tester, '/assignments/new');
      await tap(tester, find.text('Çalışan *'));
      expect(app.lastTo(_employees).queryParameters, {'active': true});
      expect(find.byType(ListTile), findsNWidgets(3));
      for (final (query, name) in [
        ('ISIK', 'Işık Ünal'),
        ('ik', 'Işık Ünal'),
        ('can', 'Can Er'),
      ]) {
        await tester.enterText(find.byType(TextField).last, query);
        await tester.pumpAndSettle();
        expect(_row(name), findsOneWidget, reason: query);
        expect(find.byType(ListTile), findsOneWidget, reason: query);
      }
      await tester.enterText(find.byType(TextField).last, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aramanızla eşleşen çalışan yok'), findsOneWidget);
      expect(app.requestCount(_employees), 1);
    });

    testWidgets('panel hatası ve boş sonuç kendi içinde (NFR-01)', (
      tester,
    ) async {
      final app = await open(
        tester,
        '/assignments/new',
        responses: {_assets: networkError},
      );
      await tap(tester, find.text('Cihaz *'));
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      app.responses[_assets] = ok(pageJson([], total: 0, totalPages: 0));
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Müsait cihaz yok'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'dell');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(app.lastTo(_assets).queryParameters['q'], 'dell');
      expect(find.text('Aramanızla eşleşen müsait cihaz yok'), findsOneWidget);
    });

    testWidgets('adresteki cihaz seçili açılır; zimmetlenemiyorsa seçilmez', (
      tester,
    ) async {
      Map<String, dynamic> asset(String status) => {
        ...assetDetailJson(),
        'status': status,
        'physicalCondition': 'NEW',
      };
      await open(
        tester,
        '/assignments/new?assetId=1',
        responses: {'/v1/assets/1': ok(asset('AVAILABLE'))},
      );
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      expect(tester.widget<ChoiceChip>(_condition('Yeni')).selected, isTrue);

      await tester.pumpWidget(const SizedBox());
      await open(
        tester,
        '/assignments/new?assetId=1',
        responses: {'/v1/assets/1': ok(asset('FAULTY'))},
      );
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsNothing);
      expect(find.textContaining('artık zimmetlenemez'), findsOneWidget);
    });

    testWidgets('listedeki "Zimmetle" formu açar; çalışanda yoktur (R14)', (
      tester,
    ) async {
      await open(
        tester,
        '/assignments',
        responses: {
          _assignments: ok(pageJson([assignmentJson()])),
        },
      );
      await tap(tester, find.text('Zimmetle'));
      expect(title('Yeni zimmet'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openAt(tester, 'EMPLOYEE', '/assignments');
      expect(find.text('Zimmetle'), findsNothing);
    });
  });

  group('T12 zimmetle, 409 (FR-24, AC-08, K5)', () {
    testWidgets('durumu değişen cihaz: ham ad görünmez, yalnızca cihaz '
        'seçimi temizlenir', (tester) async {
      final app = await open(tester, '/assignments/new');
      await fillAssign(tester);
      await tester.enterText(_field('Not'), 'Çantasıyla');
      app.responses[_assignments] = failure(
        409,
        'Cihaz zimmetlenemez: yalnızca AVAILABLE (kullanılabilir) durumdaki '
        'cihaz zimmetlenebilir',
      );
      await tap(tester, _button('Zimmetle'));
      expect(
        find.text(
          'Bu cihaz artık zimmetlenemez; durumu değişmiş. '
          'Listeden yeniden seçin.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('AVAILABLE'), findsNothing);
      await tap(tester, find.text('Kapat'));
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsNothing);
      expect(find.text('Işık Ünal'), findsOneWidget);
      expect(find.text('Çantasıyla'), findsOneWidget);
      expect(_posts(app), hasLength(1));
    });

    for (final message in [
      'Bu cihazın zaten aktif bir zimmeti var (çift zimmet engellendi)',
      'Ortak kullanım (departmana ait) cihaz kişiye zimmetlenemez',
      'Pasif çalışana zimmet yapılamaz',
    ]) {
      testWidgets('"$message" olduğu gibi; girilenler kalır', (tester) async {
        final app = await open(tester, '/assignments/new');
        await fillAssign(tester);
        app.responses[_assignments] = failure(409, message);
        await tap(tester, _button('Zimmetle'));
        expect(find.text(message), findsOneWidget);
        await tap(tester, find.text('Kapat'));
        expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
        expect(find.text('Işık Ünal'), findsOneWidget);
      });
    }

    testWidgets('sunucunun alan hatası alanın altında (NFR-03)', (
      tester,
    ) async {
      final app = await open(tester, '/assignments/new');
      await fillAssign(tester);
      app.responses[_assignments] = () =>
          jsonResponseWithFields({'employeeId': 'Sunucu çalışan hatası'});
      await tap(tester, _button('Zimmetle'));
      expect(find.text('Sunucu çalışan hatası'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('T13 iade (FR-26, AC-09, K7, K8)', () {
    /// Detaydan açılır: sonuç açan ekrana döner.
    Future<AppHarness> openReturn(
      WidgetTester tester, {
      Map<String, dynamic>? detail,
      Responses responses = const {},
    }) async {
      final app = await open(
        tester,
        '/assignments/7',
        responses: {
          '/v1/assignments/7': ok(detail ?? assignmentJson(employeeId: 12)),
          ...responses,
        },
      );
      await tap(tester, find.text('İade al'));
      expect(title('Cihaz iadesi'), findsOneWidget);
      return app;
    }

    testWidgets('durum boş gelir ve zorunludur; hasarlıda açıklama zorunlu; '
        'vazgeçilen açıklama gitmez', (tester) async {
      final app = await openReturn(tester);
      await tap(tester, _button('İade al'));
      expect(find.text('İade fiziksel durumu zorunludur'), findsOneWidget);
      expect(_field('Hasar açıklaması *'), findsNothing);

      await tap(tester, _condition('Hasarlı'));
      expect(find.text('İade fiziksel durumu zorunludur'), findsNothing);
      await tap(tester, _button('İade al'));
      expect(find.text('Hasar açıklaması zorunludur'), findsOneWidget);
      await tester.enterText(_field('Hasar açıklaması *'), 'x' * 501);
      // Uzun metin alanı büyütür; düğmenin yeni yeri bilinsin.
      await tester.pumpAndSettle();
      await tap(tester, _button('İade al'));
      expect(
        find.text('Hasar açıklaması en fazla 500 karakter'),
        findsOneWidget,
      );
      expect(_posts(app), isEmpty);

      await tester.enterText(_field('Hasar açıklaması *'), 'Ekran kırık');
      await tap(tester, _condition('İyi'));
      expect(_field('Hasar açıklaması *'), findsNothing);
      final updated = assignmentJson(
        employeeId: 12,
        assetStatus: 'AVAILABLE',
        returnType: 'RETURN',
      );
      app.responses[_return] = ok(updated);
      app.responses['/v1/assignments/7'] = ok(updated);
      await tap(tester, _button('İade al'));
      expect(_posts(app).single.data, {
        'returnCondition': 'GOOD',
        'damageDescription': null,
        'markFaulty': false,
      });
      expect(title('Zimmet #7'), findsOneWidget);
      expect(find.text('İade alındı. Cihaz: Müsait'), findsOneWidget);
      expect(find.text('Kapanan zimmet değiştirilemez'), findsOneWidget);
    });

    testWidgets('"Arızalı yap" satırı 48 dp ve kartın altında fazla boşluk '
        'bırakmaz (NFR-05)', (tester) async {
      await openReturn(tester);
      final tile = tester.getRect(find.byType(SwitchListTile));
      final card = tester.getRect(
        find.ancestor(
          of: find.byType(SwitchListTile),
          matching: find.byType(SectionCard),
        ),
      );
      final subtitle = tester.getRect(find.textContaining('Kapalıysa cihaz'));
      expect(tile.height, greaterThanOrEqualTo(48));
      expect(card.bottom - subtitle.bottom, lessThanOrEqualTo(16 + 4));
    });

    testWidgets('"Arızalı yap" gönderilir; mesaj isteği değil cevaptaki '
        'durumu yazar', (tester) async {
      final app = await openReturn(
        tester,
        responses: {
          // Cihaz bu sırada bakıma alınmış: backend isteği sessizce atlar.
          _return: ok(
            assignmentJson(assetStatus: 'IN_MAINTENANCE', returnType: 'RETURN'),
          ),
        },
      );
      await tap(tester, _condition('Hasarlı'));
      await tester.enterText(_field('Hasar açıklaması *'), ' Ekran kırık ');
      await tap(tester, find.byType(Switch));
      await tap(tester, _button('İade al'));
      expect(_posts(app).single.data, {
        'returnCondition': 'DAMAGED',
        'damageDescription': 'Ekran kırık',
        'markFaulty': true,
      });
      expect(find.text('İade alındı. Cihaz: Bakımda'), findsOneWidget);
    });

    testWidgets('bakımdaki cihazda "Arızalı yap" sunulmaz', (tester) async {
      await openReturn(
        tester,
        detail: assignmentJson(employeeId: 12, assetStatus: 'IN_MAINTENANCE'),
      );
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('409: mesajdan sonra form kapanır, detay yenilenir', (
      tester,
    ) async {
      const message = 'Bu zimmet zaten iade edilmiş veya bulunamadı';
      final app = await openReturn(
        tester,
        responses: {_return: failure(409, message)},
      );
      await tap(tester, _condition('İyi'));
      app.responses['/v1/assignments/7'] = ok(
        assignmentJson(returnType: 'RETURN'),
      );
      await tap(tester, _button('İade al'));
      expect(find.text(message), findsOneWidget);
      await tap(tester, find.text('Kapat'));
      expect(title('Zimmet #7'), findsOneWidget);
      expect(find.text('Kapanan zimmet değiştirilemez'), findsOneWidget);
    });
  });

  group('T14 devir (FR-27, K9)', () {
    Future<AppHarness> openTransfer(
      WidgetTester tester, {
      Responses responses = const {},
    }) async {
      final app = await open(
        tester,
        '/assignments',
        responses: {
          _assignments: ok(pageJson([assignmentJson(acknowledged: true)])),
          '/v1/assignments/7': ok(assignmentJson(acknowledged: true)),
          ...responses,
        },
      );
      await tap(tester, find.text('Dell Latitude 5440'));
      await tap(tester, find.text('Devret'));
      expect(title('Cihaz devri'), findsOneWidget);
      return app;
    }

    testWidgets('şimdiki sahibi pasif; tek istek; yeni zimmet eskisinin '
        'yerine açılır, geri tuşu listeye döner', (tester) async {
      final app = await openTransfer(
        tester,
        responses: {
          _transfer: () async => jsonResponse(
            assignmentJson(id: 9, employeeId: 40, employeeName: 'Işık Ünal'),
            201,
          ),
          '/v1/assignments/9': ok(
            assignmentJson(id: 9, employeeId: 40, employeeName: 'Işık Ünal'),
          ),
        },
      );
      await tap(tester, _button('Devret'));
      expect(find.text('Yeni çalışan zorunludur'), findsOneWidget);
      expect(find.text('Fiziksel durum zorunludur'), findsOneWidget);

      await tap(tester, find.text('Yeni çalışan *'));
      await tap(tester, find.textContaining('Cihaz zaten bu çalışanda'));
      expect(find.text('Çalışan seç'), findsOneWidget);
      await tap(tester, _row('Işık Ünal'));
      await tap(tester, _condition('İyi'));
      await tap(tester, _button('Devret'));
      expect(_posts(app).single.path, _transfer);
      expect(_posts(app).single.data, {
        'newEmployeeId': 40,
        'condition': 'GOOD',
        'damageDescription': null,
      });
      expect(find.text('Cihaz devredildi'), findsOneWidget);
      expect(title('Zimmet #9'), findsOneWidget);
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Zimmetler'), findsOneWidget);
    });

    testWidgets('409: cihaz bu sırada bakıma alınmış; ham ad görünmez, form '
        'kapanır', (tester) async {
      final app = await openTransfer(
        tester,
        responses: {
          _transfer: failure(409, 'Cihaz zimmetlenemez: yalnızca AVAILABLE'),
        },
      );
      await pick(tester, 'Yeni çalışan', 'Can Er');
      await tap(tester, _condition('İyi'));
      app.responses['/v1/assignments/7'] = ok(
        assignmentJson(acknowledged: true, assetStatus: 'IN_MAINTENANCE'),
      );
      await tap(tester, _button('Devret'));
      expect(
        find.text('Bu cihaz şu anda devredilemez; durumu değişmiş.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Kapat'));
      expect(find.text('Bakımdaki cihaz devredilemez'), findsOneWidget);
      expect(find.text('Devret'), findsNothing);
    });

    testWidgets('409: pasif çalışan; form açık kalır', (tester) async {
      await openTransfer(
        tester,
        responses: {_transfer: failure(409, 'Pasif çalışana zimmet yapılamaz')},
      );
      await pick(tester, 'Yeni çalışan', 'Can Er');
      await tap(tester, _condition('İyi'));
      await tap(tester, _button('Devret'));
      await tap(tester, find.text('Kapat'));
      expect(title('Cihaz devri'), findsOneWidget);
      expect(find.text('Can Er'), findsOneWidget);
    });
  });

  group('açılış (NFR-01)', () {
    for (final (path, name) in [('return', 'iade'), ('transfer', 'devir')]) {
      testWidgets('$name: kapanmış zimmette form açılmaz', (tester) async {
        await open(
          tester,
          '/assignments/7/$path',
          responses: {
            '/v1/assignments/7': ok(assignmentJson(returnType: 'RETURN')),
          },
        );
        expect(find.text('Bu zimmet zaten kapanmış'), findsOneWidget);
        await tap(tester, find.text('Geri dön'));
        expect(title('Zimmetler'), findsOneWidget);
      });
    }

    testWidgets('devir: bakımdaki cihazda form açılmaz, nedeni yazar', (
      tester,
    ) async {
      await open(
        tester,
        '/assignments/7/transfer',
        responses: {
          '/v1/assignments/7': ok(
            assignmentJson(assetStatus: 'IN_MAINTENANCE'),
          ),
        },
      );
      expect(find.text('Bakımdaki cihaz devredilemez'), findsOneWidget);
    });

    testWidgets('kayıt gelmezse "Tekrar dene"', (tester) async {
      final app = await open(
        tester,
        '/assignments/7/return',
        responses: {'/v1/assignments/7': networkError},
      );
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      app.responses['/v1/assignments/7'] = ok(assignmentJson());
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Şimdiki zimmet'), findsOneWidget);
    });
  });

  group('T17 form (K12, K13)', () {
    testWidgets('ağ hatası: "kaydedilmiş olabilir", girilenler kalır; çift '
        'dokunma tek istek (NFR-04)', (tester) async {
      final app = await open(tester, '/assignments/new');
      await fillAssign(tester);
      final pending = Completer<ResponseBody>();
      app.responses[_assignments] = () => pending.future;
      final button = _button('Zimmetle');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      final center = tester.getCenter(button);
      await tester.tapAt(center);
      await tester.pump();
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_posts(app), hasLength(1));
      pending.completeError(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('İşlem kaydedilmiş olabilir'), findsOneWidget);
      expect(find.text('Işık Ünal'), findsOneWidget);
    });

    testWidgets('değişiklik varken çıkış onay ister; boş form sorusuz '
        'kapanır (NFR-08)', (tester) async {
      await open(tester, '/assignments/7');
      Future<void> openForm() async {
        await tap(tester, find.text('İşlemler'));
        await tap(tester, _row('İade al'));
      }

      await openForm();
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Zimmet #7'), findsOneWidget);
      await openForm();
      await tap(tester, _condition('İyi'));
      await tap(tester, find.byTooltip('Geri'));
      expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
      await tap(tester, find.text('Vazgeç'));
      expect(title('Cihaz iadesi'), findsOneWidget);
      await tap(tester, find.byTooltip('Geri'));
      await tap(tester, find.text('Çık'));
      expect(title('Zimmet #7'), findsOneWidget);
    });

    testWidgets('alanlar ekran okuyucuda düğme ve adıyla okunur (NFR-09)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester, '/assignments/new');
      for (final label in ['Cihaz *', 'Çalışan *']) {
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
      semantics.dispose();
    });

    for (final size in const [
      Size(360, 640),
      Size(640, 360),
      Size(800, 1000),
    ]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()}, %130 yazı: '
          'taşma yok; klavye açıkken alan görünür (NFR-05)', (tester) async {
        await open(tester, '/assignments/new', size: size, textScale: 1.3);
        await tap(tester, _button('Zimmetle'));
        expect(tester.takeException(), isNull);
        await tap(tester, find.text('Cihaz *'));
        expect(tester.takeException(), isNull);
        await tap(tester, _row('A-0001 · Dizüstü Bilgisayar'));
        await tap(tester, find.text('Çalışan *'));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await open(tester, '/assignments/7/return', size: size, textScale: 1.3);
        await tap(tester, _condition('Hasarlı'));
        final keyboard = size.height * 0.4;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.showKeyboard(_field('Hasar açıklaması *'));
        await tester.pumpAndSettle();
        final field = tester.getRect(
          find.descendant(
            of: _field('Hasar açıklaması *'),
            matching: find.byType(EditableText),
          ),
        );
        expect(field.top, lessThan(size.height - keyboard));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
