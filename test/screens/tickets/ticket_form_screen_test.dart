import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const _tickets = '/v1/tickets';
const _all = '/v1/assets';
const _mine = '/v1/assets/my';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  /// Liste (GET) ve talep açma (POST) aynı adrestedir; sahte sunucu metoda bakamadığı için
  /// form açılana kadar liste, sonra [create] döner.
  Future<AppHarness> open(
    WidgetTester tester,
    String role, {
    String location = '/tickets/new',
    Responses responses = const {},
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    role,
    location,
    responses: responses,
    size: size,
    textScale: textScale,
  );

  Future<ResponseBody> created() async => jsonResponse(ticketDetailJson(), 201);
  Future<void> send(WidgetTester tester) async {
    // Uzun metin alanı büyütür; düğmenin yeni yeri bilinsin.
    await tester.pumpAndSettle();
    await tap(tester, find.text('Talebi gönder'));
  }

  testWidgets('T14 EMPLOYEE: öncelik yok ve istekte de gitmez; açılınca detay '
      'gelir (FR-30, K3)', (tester) async {
    final app = await open(tester, 'EMPLOYEE');
    expect(title('Yeni talep'), findsOneWidget);
    expect(find.text('Önceliği BT ekibi belirler.'), findsOneWidget);
    expect(find.text('Kritik'), findsNothing);
    await tester.enterText(_field('Başlık *'), ' Yazıcı çalışmıyor ');
    await tester.enterText(_field('Açıklama'), 'Kâğıt sıkışıyor');
    await tap(tester, find.widgetWithText(ChoiceChip, 'Donanım'));
    app.responses[_tickets] = created;
    await send(tester);
    final sent = app.sent.lastWhere((r) => r.method == 'POST');
    expect(sent.path, _tickets);
    expect(sent.data, {
      'title': 'Yazıcı çalışmıyor',
      'description': 'Kâğıt sıkışıyor',
      'ticketType': 'INCIDENT',
      'category': 'HARDWARE',
      'assetId': null,
    });
    expect(title('Talep #12'), findsOneWidget);
    expect(find.text('Talebiniz oluşturuldu: #12'), findsOneWidget);
    expect(app.requests, isNot(contains(_all)));
  });

  testWidgets('T14 yetkili: tür, öncelik ve aranan cihazla açar (FR-30)', (
    tester,
  ) async {
    final app = await open(tester, 'IT_STAFF');
    await tester.enterText(_field('Başlık *'), 'Yeni monitör');
    await tap(tester, find.text('İstek'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Yüksek'));
    await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
    await tester.enterText(find.byType(TextField).last, 'dell');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.lastTo(_all).queryParameters['q'], 'dell');
    await tap(tester, find.widgetWithText(ListTile, 'Dell Latitude 5440'));
    expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
    app.responses[_tickets] = created;
    await send(tester);
    final data = app.sent.lastWhere((r) => r.method == 'POST').data as Map;
    expect(
      (data['ticketType'], data['priority'], data['assetId']),
      ('REQUEST', 'HIGH', 1),
    );
    expect(app.requests, isNot(contains(_mine)));
  });

  testWidgets('T14 çalışan yalnızca kendi cihazından seçer, kaldırabilir; '
      'cihazı yoksa söylenir (FR-30)', (tester) async {
    final app = await open(tester, 'EMPLOYEE');
    await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
    expect(app.requests, contains(_mine));
    expect(app.requests, isNot(contains(_all)));
    await tap(tester, find.widgetWithText(ListTile, 'Dell Latitude 5440'));
    await tap(tester, find.byTooltip('Cihazı kaldır'));
    app.responses[_mine] = ok(<Object>[]);
    await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
    expect(find.text('Üzerinize zimmetli cihaz yok'), findsOneWidget);
  });

  testWidgets('T14 cihaz paneli kapanınca klavye geri açılmaz (E1)', (
    tester,
  ) async {
    await open(tester, 'EMPLOYEE');
    await tap(tester, _field('Açıklama'));
    expect(tester.testTextInput.isVisible, isTrue);
    await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
    await tap(tester, find.widgetWithText(ListTile, 'Dell Latitude 5440'));
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('T10 detayda panel kapanınca klavye yorum alanına dönmez (E2)', (
    tester,
  ) async {
    await openAt(
      tester,
      'IT_STAFF',
      '/tickets/12',
      responses: {'/v1/tickets/12': ok(ticketDetailJson())},
    );
    await tap(tester, find.widgetWithText(TextField, 'Yorum yaz'));
    expect(tester.testTextInput.isVisible, isTrue);
    await tap(tester, find.text('İşlemler'));
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('Önceliği değiştir'), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('T14 seçili kategoride onay işareti ikonun üstüne binmez (E1)', (
    tester,
  ) async {
    await open(tester, 'EMPLOYEE');
    ChoiceChip chip(String label) =>
        tester.widget(find.widgetWithText(ChoiceChip, label));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Donanım'));
    expect(chip('Donanım').selected, isTrue);
    expect(chip('Donanım').avatar, isNull);
    expect(chip('Yazılım').avatar, isNotNull);
  });

  testWidgets('T14 cihaz listesi gelmezse panelde yeniden denenir (NFR-01)', (
    tester,
  ) async {
    final app = await open(
      tester,
      'EMPLOYEE',
      responses: {_mine: networkError},
    );
    await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_mine] = ok([assetListItemJson()]);
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
  });

  testWidgets('T14 cihaz bağlantısı bozuksa form yine açılır', (tester) async {
    for (final location in [
      '/tickets/new?assetId=1',
      '/tickets/new?assetId=abc',
    ]) {
      await open(
        tester,
        'EMPLOYEE',
        location: location,
        responses: {'/v1/assets/1': failure(403, 'x')},
      );
      expect(find.text('Cihaz seç (isteğe bağlı)'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T14 alan kuralları alanın altında, istek gitmez (NFR-03)', (
    tester,
  ) async {
    final app = await open(tester, 'EMPLOYEE');
    await send(tester);
    expect(find.text('Başlık zorunludur'), findsOneWidget);
    await tester.ensureVisible(_field('Başlık *'));
    await tester.enterText(_field('Başlık *'), 'x' * 201);
    await tester.enterText(_field('Açıklama'), 'x' * 5001);
    await send(tester);
    // Hatalı alan ekrandadır.
    expect(
      find.text('Başlık en fazla 200 karakter').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Açıklama en fazla 5000 karakter'), findsOneWidget);
    expect(app.sent.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('T14 sunucunun alan hatası alanda görünür; ağ hatasında çift '
      'kayıt uyarısı çıkar, girilenler kalır (K11)', (tester) async {
    final app = await open(tester, 'EMPLOYEE');
    await tester.enterText(_field('Başlık *'), 'Yazıcı');
    app.responses[_tickets] = () =>
        jsonResponseWithFields({'title': 'Sunucu başlık hatası'});
    await send(tester);
    expect(find.text('Sunucu başlık hatası'), findsOneWidget);

    app.responses[_tickets] = networkError;
    await send(tester);
    expect(find.textContaining('Talep oluşmuş olabilir'), findsOneWidget);
    expect(find.text('Yazıcı'), findsOneWidget);
    expect(title('Yeni talep'), findsOneWidget);
  });

  testWidgets('T14 çift dokunma tek talep açar', (tester) async {
    final app = await open(tester, 'EMPLOYEE');
    await tester.enterText(_field('Başlık *'), 'Yazıcı');
    final pending = Completer<ResponseBody>();
    app.responses[_tickets] = () => pending.future;
    final button = find.text('Talebi gönder');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final center = tester.getCenter(button);
    await tester.tapAt(center);
    await tester.pump();
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.sent.where((r) => r.method == 'POST'), hasLength(1));
    // Talep oluşunca alttaki liste de yenilenir (iş kuralı 12).
    app.responses[_tickets] = ok(pageJson([ticketItemJson()]));
    final lists = app.requestCount(_tickets);
    pending.complete(await created());
    await tester.pumpAndSettle();
    expect(app.requestCount(_tickets), lists + 1);
    expect(title('Talep #12'), findsOneWidget);
    expect(find.text('Açıklama'), findsOneWidget);
  });

  testWidgets(
    'T14 yazılanlar varken çıkış onay ister; boş form sorusuz kapanır '
    '(NFR-08)',
    (tester) async {
      final app = await openAt(tester, 'EMPLOYEE', '/tickets');
      await tap(tester, find.text('Talep aç'));
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Taleplerim'), findsOneWidget);

      await tap(tester, find.text('Talep aç'));
      await tester.enterText(_field('Başlık *'), 'Yazıcı');
      await tester.pump();
      await tap(tester, find.byTooltip('Geri'));
      expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
      await tap(tester, find.text('Vazgeç'));
      expect(find.text('Yazıcı'), findsOneWidget);

      // Gönderince detay formun yerine açılır, geri tuşu listeye döner.
      app.responses[_tickets] = created;
      await send(tester);
      app.responses[_tickets] = ok(pageJson([ticketItemJson()]));
      await tap(tester, find.byTooltip('Geri'));
      expect(title('Taleplerim'), findsOneWidget);
    },
  );

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T16 form ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await open(
        tester,
        'ADMIN',
        location: '/tickets/new?assetId=1',
        size: size,
        textScale: 1.3,
      );
      await send(tester);
      expect(tester.takeException(), isNull);
      await tap(tester, find.byTooltip('Cihazı kaldır'));
      await tap(tester, find.text('Cihaz seç (isteğe bağlı)'));
      expect(tester.takeException(), isNull);
    });
  }
}
