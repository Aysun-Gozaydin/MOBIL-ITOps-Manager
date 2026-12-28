import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/date_field.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_maintenance.dart';
import '../../fakes/sample_tickets.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _path = '/v1/maintenance';
const _one = '/v1/maintenance/5';

void main() {
  Finder button(String label) => find.widgetWithText(FilledButton, label);
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder row(String text) => find.widgetWithText(ListTile, text);

  List<RequestOptions> writes(AppHarness app) => [
    for (final r in app.sent)
      if (r.method != 'GET') r,
  ];

  Future<ResponseBody> created() async =>
      jsonResponse(maintenanceDetailJson(), 201);

  Future<AppHarness> open(
    WidgetTester tester, [
    String location = '/maintenance/new',
    Responses responses = const {},
  ]) => openAt(
    tester,
    'IT_STAFF',
    location,
    size: const Size(400, 1200),
    responses: responses,
  );

  /// Cihazı seçili gelen formda tür ve bugünün tarihini doldurur.
  Future<void> fill(WidgetTester tester) async {
    await tap(tester, find.widgetWithText(ChoiceChip, 'Düzeltici bakım'));
    await tap(tester, find.byType(DateField));
    await tap(tester, find.text('Tamam'));
  }

  group('T10 yeni plan (FR-38)', () {
    testWidgets('eksik alan doldurulunca hatası hemen kalkar (NFR-03)', (
      tester,
    ) async {
      await open(tester, '/maintenance/new?assetId=1');
      await tap(tester, button('Bakımı planla'));
      expect(find.text('Planlanan tarih zorunludur'), findsOneWidget);
      await fill(tester);
      expect(find.text('Bakım türü zorunludur'), findsNothing);
      expect(find.text('Planlanan tarih zorunludur'), findsNothing);
    });

    testWidgets('zorunlu alanlar boşken istek gitmez (NFR-03)', (tester) async {
      final app = await open(tester);
      await tap(tester, button('Bakımı planla'));
      for (final message in [
        'Cihaz zorunludur',
        'Bakım türü zorunludur',
        'Planlanan tarih zorunludur',
      ]) {
        expect(find.text(message), findsOneWidget);
      }
      expect(writes(app), isEmpty);
    });

    testWidgets('cihaz, tür, tarih ve sorumlu gider; detay formun yerine '
        'açılır', (tester) async {
      final app = await open(tester);
      await tap(tester, find.text('Cihaz *'));
      await tap(tester, row('Dell Latitude 5440'));
      await fill(tester);
      expect(find.text('26.12.2026'), findsOneWidget);
      await tap(tester, find.text('Atanmamış'));
      expect(find.text('0 süren bakım · 4 işlemdeki talep'), findsOneWidget);
      await tap(tester, row('Deniz Kurt'));
      await tester.enterText(field('Açıklama'), ' Fan sesi ');
      app.responses[_path] = created;
      await tap(tester, button('Bakımı planla'));
      final request = writes(app).single;
      expect((request.method, request.path), ('POST', _path));
      expect(request.data, {
        'assetId': 1,
        'maintenanceType': 'CORRECTIVE',
        'scheduledDate': '2026-12-26',
        'assignedToId': 32,
        'ticketId': null,
        'serviceProvider': null,
        'description': 'Fan sesi',
      });
      expect(find.text('Bakım planlandı'), findsOneWidget);
      expect(title('Bakım #5'), findsOneWidget);
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Bakım planla'), findsNothing);
    });

    testWidgets('geçmiş gün takvimde seçilemez', (tester) async {
      await open(tester, '/maintenance/new?assetId=1');
      await tap(tester, find.byType(DateField));
      // Uygulamanın günü 26 Aralık 2026.
      await tester.tap(find.text('25'));
      await tap(tester, find.text('Tamam'));
      expect(find.text('26.12.2026'), findsOneWidget);
    });

    testWidgets('form açıkken gün değişirse tarih reddedilir (NFR-03)', (
      tester,
    ) async {
      final app = await open(tester, '/maintenance/new?assetId=1');
      await fill(tester);
      app.now = DateTime(2026, 12, 27, 0, 5);
      await tap(tester, button('Bakımı planla'));
      expect(find.text('Planlanan tarih bugünden önce olamaz'), findsOneWidget);
      expect(writes(app), isEmpty);
    });

    testWidgets('emekli cihaz panelde pasif, adresle gelirse seçilmez', (
      tester,
    ) async {
      await open(tester, '/maintenance/new?assetId=1', {
        '/v1/assets/1': ok({...assetDetailJson(), 'status': 'RETIRED'}),
        '/v1/assets': ok(pageJson([assetListItemJson(status: 'RETIRED')])),
      });
      expect(find.text('Emekli cihaza bakım planlanamaz'), findsOneWidget);
      await tap(tester, find.text('Cihaz *'));
      final tile = tester.widget<ListTile>(row('Dell Latitude 5440'));
      expect(tile.enabled, isFalse);
      expect(
        find.textContaining('\nEmekli cihaza bakım planlanamaz'),
        findsOneWidget,
      );
    });

    testWidgets('talep kendi cihazıyla bağlanır; cihaz değişince bağ kalkar', (
      tester,
    ) async {
      final app = await open(tester, '/maintenance/new?assetId=1&ticketId=12', {
        '/v1/assets': ok(pageJson([assetListItemJson(id: 2, tag: 'A-0002')])),
      });
      expect(find.text('Bağlı talep'), findsOneWidget);
      await fill(tester);
      app.responses[_path] = networkError;
      await tap(tester, button('Bakımı planla'));
      expect((writes(app).single.data as Map)['ticketId'], 12);
      await tap(tester, find.text('Cihaz *'));
      await tap(tester, row('Dell Latitude 5440'));
      expect(find.text('Bağlı talep'), findsNothing);
    });

    testWidgets('ağ hatası: yazılanlar kalır, listeye bakması söylenir '
        '(NFR-01)', (tester) async {
      final app = await open(tester, '/maintenance/new?assetId=1');
      await fill(tester);
      await tester.enterText(field('Açıklama'), 'Fan sesi');
      app.responses[_path] = networkError;
      await tap(tester, button('Bakımı planla'));
      expect(
        find.text(
          '${AppErrorMessages.network} Bakım oluşmuş olabilir; yeniden '
          'göndermeden önce listeyi kontrol edin.',
        ),
        findsOneWidget,
      );
      expect(find.text('Fan sesi'), findsOneWidget);
    });

    testWidgets('sunucunun alan ve sorumlu hatası alanın altında (NFR-03)', (
      tester,
    ) async {
      final app = await open(tester, '/maintenance/new?assetId=1');
      await fill(tester);
      app.responses[_path] = () => jsonResponseWithFields({
        'serviceProvider': 'Servis sağlayıcı en fazla 150 karakter',
      });
      await tap(tester, button('Bakımı planla'));
      expect(
        find.text('Servis sağlayıcı en fazla 150 karakter'),
        findsOneWidget,
      );
      app.responses[_path] = failure(
        400,
        'Yalnızca aktif BT personeline (IT_STAFF) atama yapılabilir',
      );
      await tap(tester, button('Bakımı planla'));
      expect(
        find.text('Bu kişiye artık bakım atanamıyor. Başka birini seçin.'),
        findsOneWidget,
      );
      expect(find.textContaining('IT_STAFF'), findsNothing);
    });

    testWidgets('yazılmış formdan çıkış onay ister', (tester) async {
      await openAt(tester, 'IT_STAFF', '/maintenance');
      await tap(tester, find.byType(FloatingActionButton));
      await tester.enterText(field('Açıklama'), 'x');
      await tap(tester, find.byTooltip('Geri'));
      await tap(tester, find.text('Vazgeç'));
      expect(title('Bakım planla'), findsOneWidget);
      await tap(tester, find.byTooltip('Geri'));
      await tap(tester, button('Çık'));
      expect(title('Bakımlar'), findsOneWidget);
    });
  });

  group('T11 düzenleme (FR-40)', () {
    final full = maintenanceJson(
      status: 'IN_PROGRESS',
      scheduledDate: '2026-12-13',
      cost: 1850.5,
      coveredByWarranty: true,
      serviceProvider: 'Anadolu Bilişim',
      partsReplaced: 'Fan',
      ticketId: 12,
    );
    const unchanged = {
      'scheduledDate': '2026-12-13',
      'assignedToId': 3,
      'cost': 1850.5,
      'coveredByWarranty': true,
      'serviceProvider': 'Anadolu Bilişim',
      'description': 'Toz temizliği',
      'partsReplaced': 'Fan',
    };

    testWidgets('bütün alanlar dolu gelir ve değişmeden geri gider; geçmiş '
        'tarih kalabilir', (tester) async {
      final app = await open(tester, '/maintenance/5/edit', {
        _one: ok(maintenanceDetailJson(full)),
      });
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      expect(find.text('#12'), findsOneWidget);
      expect(find.text('1850,5'), findsOneWidget);
      await tap(tester, button('Kaydet'));
      final request = writes(app).single;
      expect((request.method, request.path), ('PUT', _one));
      expect(request.data, unchanged);
    });

    testWidgets('virgüllü maliyet; boşaltılan alan null gider', (tester) async {
      final app = await open(tester, '/maintenance/5/edit', {
        _one: ok(maintenanceDetailJson(full)),
      });
      await tester.enterText(field('Maliyet'), '100,25');
      await tester.enterText(field('Değişen parça'), '');
      await tap(tester, find.text('Mehmet Kaya'));
      await tap(tester, row('Atanmamış'));
      await tap(tester, find.byType(Switch));
      await tap(tester, button('Kaydet'));
      expect(writes(app).single.data, {
        ...unchanged,
        'cost': 100.25,
        'partsReplaced': null,
        'assignedToId': null,
        'coveredByWarranty': false,
      });
    });

    testWidgets('sınırlar istek gitmeden söylenir (NFR-03)', (tester) async {
      final app = await open(tester, '/maintenance/5/edit', {
        _one: ok(maintenanceDetailJson(full)),
      });
      for (final (label, value, message) in [
        ('Maliyet', '-1', 'Maliyet negatif olamaz'),
        ('Maliyet', '1,234', 'Maliyet en fazla 10 basamak ve 2 ondalık'),
        ('Değişen parça', 'x' * 501, 'Değişen parçalar en fazla 500 karakter'),
        ('Açıklama', 'x' * 5001, 'Açıklama en fazla 5000 karakter'),
        (
          'Servis sağlayıcı',
          'x' * 151,
          'Servis sağlayıcı en fazla 150 karakter',
        ),
      ]) {
        await tester.enterText(field(label), value);
        // Odaktaki alan sayfayı kendine geri kaydırır, düğme ekran dışında kalırdı.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tap(tester, button('Kaydet'));
        expect(find.text(message), findsOneWidget);
      }
      expect(writes(app), isEmpty);
    });

    testWidgets('kayıttan sonra detay yeni değerlerle görünür (NFR-02)', (
      tester,
    ) async {
      final app = await open(tester, '/maintenance/5', {
        _one: ok(maintenanceDetailJson(full)),
      });
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('Düzenle'));
      app.responses[_one] = ok(
        maintenanceDetailJson({...full, 'cost': 100, 'partsReplaced': 'Pil'}),
      );
      await tap(tester, button('Kaydet'));
      expect(title('Bakım #5'), findsOneWidget);
      expect(find.text('Kaydedildi'), findsOneWidget);
      expect(find.text('100,00 ₺'), findsOneWidget);
      expect(find.text('Pil'), findsOneWidget);
    });

    testWidgets('kapanmış kayıt formu açmaz; kaydederken kapanmışsa pencere '
        've detaya dönüş', (tester) async {
      final app = await open(tester, '/maintenance/5', {
        _one: ok(maintenanceDetailJson(full)),
      });
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('Düzenle'));
      const message =
          'Tamamlanmış veya iptal edilmiş bakım kaydı değiştirilemez';
      app.responses[_one] = failure(409, message);
      await tap(tester, button('Kaydet'));
      expect(find.text(message), findsOneWidget);
      app.responses[_one] = ok(
        maintenanceDetailJson({...full, 'status': 'COMPLETED'}),
      );
      await tap(tester, find.text('Kapat'));
      expect(title('Bakım #5'), findsOneWidget);
      expect(find.text('Kapanan bakım kaydı değiştirilemez'), findsOneWidget);
    });

    testWidgets('kapanmış kaydın düzenleme adresi nedeni söyler', (
      tester,
    ) async {
      await open(tester, '/maintenance/5/edit', {
        _one: ok(maintenanceDetailJson({...full, 'status': 'CANCELLED'})),
      });
      expect(find.text('Kapanan bakım kaydı değiştirilemez'), findsOneWidget);
      expect(button('Kaydet'), findsNothing);
      expect(button('Geri dön'), findsOneWidget);
    });
  });

  group('T12 diğer ekranlar', () {
    testWidgets('durum değişince cihaz detayı, liste ve ana sayfa yeniden '
        'istenir (NFR-02)', (tester) async {
      final app = await openAt(tester, 'ADMIN', '/home');
      await tap(tester, find.text('Cihazlar').last);
      await tap(tester, find.text('Dell Latitude 5440').first);
      await tap(tester, find.text('Bakım kayıtları'));
      expect(app.lastTo(_path).queryParameters['assetId'], 1);
      await tap(tester, find.text('Dell Latitude 5440').last);
      app.responses['$_one/status'] = ok(
        maintenanceDetailJson(maintenanceJson(status: 'IN_PROGRESS')),
      );
      const watched = [
        '/v1/assets',
        '/v1/assets/1',
        '/v1/assets/1/timeline',
        _path,
      ];
      final before = {for (final p in watched) p: app.requestCount(p)};
      final overview = app.requestCount('/v1/reports/overview');
      await tap(tester, button('Başlat'));
      await tap(tester, button('Başlat').last);
      for (final p in watched) {
        expect(app.requestCount(p), before[p]! + 1, reason: p);
      }
      // Ana sayfa görünür olunca yeniler.
      for (var i = 0; i < 3; i++) {
        await tap(tester, find.byTooltip('Geri').last);
      }
      await tap(tester, find.text('Ana sayfa').last);
      expect(app.requestCount('/v1/reports/overview'), greaterThan(overview));
    });

    for (final (role, status, opens, plans) in const [
      ('ADMIN', 'AVAILABLE', true, true),
      ('IT_STAFF', 'RETIRED', true, false),
      ('EMPLOYEE', 'ASSIGNED', false, false),
    ]) {
      testWidgets('cihaz detayı, $role, $status: "Bakım" bölümü (FR-38, R14)', (
        tester,
      ) async {
        await openAt(
          tester,
          role,
          '/assets/1',
          size: const Size(400, 2600),
          responses: {
            '/v1/assets/1': ok({...assetDetailJson(), 'status': status}),
          },
        );
        expect(
          find.text('Bakım kayıtları'),
          opens ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Bakım planla'),
          plans ? findsOneWidget : findsNothing,
        );
        if (!plans) return;
        await tap(tester, find.text('Bakım planla'));
        expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      });
    }

    for (final (status, assetId, plans) in const [
      ('OPEN', 1, true),
      ('WAITING', 1, true),
      ('RESOLVED', 1, false),
      ('OPEN', null, false),
    ]) {
      testWidgets('talep $status, cihaz $assetId: "Bakım planla" '
          '${plans ? 'var' : 'yok'} (FR-38)', (tester) async {
        await openAt(
          tester,
          'IT_STAFF',
          '/tickets/12',
          responses: {
            '/v1/tickets/12': ok(
              ticketDetailJson(
                ticket: {
                  ...ticketItemJson(status: status, assigneeId: 32),
                  'assetId': assetId,
                },
              ),
            ),
          },
        );
        final action = find.text('Bakım planla');
        expect(action, plans ? findsOneWidget : findsNothing);
        if (!plans) return;
        await tap(tester, action);
        expect(find.text('#12'), findsOneWidget);
        expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      });
    }
  });

  for (final size in checkedSizes) {
    for (final location in ['/maintenance/new', '/maintenance/5/edit']) {
      testWidgets('T13 $location ${size.width.toInt()}×${size.height.toInt()}, '
          '%130 yazı: taşma yok (NFR-05)', (tester) async {
        await openAt(tester, 'ADMIN', location, size: size, textScale: 1.3);
        final submit = find.byType(FilledButton).last;
        await tap(tester, submit);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
