import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_catalog.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _api = '/v1/asset-categories';
const _duplicate = 'Bu isimde bir kategori zaten var';
const _mayBeSaved =
    'Kayıt oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin.';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

void main() {
  Future<AppHarness> open(
    WidgetTester tester,
    String location, {
    String role = 'IT_STAFF',
    Responses responses = const {},
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    role,
    location,
    size: size,
    textScale: textScale,
    responses: {_api: ok(categoriesJson()), ...responses},
  );

  Iterable<Object?> bodies(AppHarness app, String method) =>
      app.sent.where((r) => r.method == method).map((r) => r.data);

  testWidgets('T12 liste: cihaz sayısı, bakım aralığı, toplam (FR-55)', (
    tester,
  ) async {
    await open(tester, '/categories');
    final rows = tester.widgetList<AppListRow>(find.byType(AppListRow));
    expect(
      [for (final row in rows) (row.title, row.details)],
      [
        ('Ağ Cihazı', '12 cihaz · 180 günde bir bakım'),
        ('Dizüstü Bilgisayar', '60 cihaz · 365 günde bir bakım'),
        ('Monitör', '25 cihaz · Periyodik bakım yok'),
        ('Telefon', '0 cihaz · Periyodik bakım yok'),
        ('Yazıcı', '8 cihaz · 90 günde bir bakım'),
      ],
    );
    expect(find.text('5 kategori · Emekli cihazlar dahildir'), findsOneWidget);
  });

  testWidgets('T12 boş liste ve hata (NFR-01)', (tester) async {
    final app = await open(
      tester,
      '/categories',
      responses: {_api: networkError},
    );
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_api] = ok(<Object>[]);
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Henüz kategori yok'), findsOneWidget);
  });

  testWidgets('T12 ekleme: zorunlu alanlar, gövde, liste yenilenir (FR-56, '
      'NFR-03)', (tester) async {
    final app = await open(tester, '/categories');
    await tap(tester, find.text('Kategori ekle'));
    expect(find.text('Kategori sonradan silinemez.'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Kategori ekle');
    await tap(tester, submit);
    expect(find.text('Kategori adı zorunludur'), findsOneWidget);
    expect(find.text('Teknik özellik türü zorunludur'), findsOneWidget);
    expect(bodies(app, 'POST'), isEmpty);

    await _type(tester, 'Ad *', 'Tarayıcı');
    await tap(tester, find.widgetWithText(ChoiceChip, 'Yok'));
    app.responses[_api] = () async => app.sent.last.method == 'POST'
        ? jsonResponse(categoryJson(id: 9, name: 'Tarayıcı'), 201)
        : jsonResponse([
            ...categoriesJson(),
            categoryJson(id: 9, name: 'Tarayıcı', type: 'NONE'),
          ], 200);
    await tap(tester, submit);
    expect(bodies(app, 'POST'), [
      {'name': 'Tarayıcı', 'specType': 'NONE', 'maintenanceIntervalDays': null},
    ]);
    expect(title('Kategoriler'), findsOneWidget);
    expect(find.text('Kategori eklendi'), findsOneWidget);
    expect(find.text('Tarayıcı'), findsOneWidget);
  });

  testWidgets('T12 benzer ad telefonda reddedilir; kendi adı serbest (FR-56, '
      'AC-17)', (tester) async {
    final app = await open(tester, '/categories/1/edit');
    await _type(tester, 'Ad *', 'MONİTÖR');
    await tap(tester, find.text('Kaydet'));
    expect(find.text(_duplicate), findsOneWidget);
    expect(bodies(app, 'PUT'), isEmpty);

    app.responses['$_api/1'] = ok(categoryJson());
    await _type(tester, 'Ad *', 'YAZICI');
    await tap(tester, find.text('Kaydet'));
    expect(bodies(app, 'PUT'), [
      {'name': 'YAZICI', 'specType': 'PRINTER', 'maintenanceIntervalDays': 90},
    ]);
    expect(find.text('Kaydedildi'), findsOneWidget);
  });

  testWidgets('T12 cihazı olan kategoride tür kilitli, olmayanda değil '
      '(FR-56)', (tester) async {
    await open(tester, '/categories/1/edit');
    expect(find.text('8 cihaz olduğu için değiştirilemez'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(
      find.textContaining('bütün cihazların bakım ihtiyacı yeniden'),
      findsOneWidget,
    );
  });

  testWidgets('T12 boş kategoride tür değişir, silinen aralık null gider '
      '(FR-56)', (tester) async {
    final app = await open(
      tester,
      '/categories/5/edit',
      responses: {
        _api: ok([categoryJson(id: 5, name: 'Telefon', interval: 30)]),
        '$_api/5': ok(categoryJson(id: 5)),
      },
    );
    await tap(tester, find.widgetWithText(ChoiceChip, 'Ağ cihazı'));
    await _type(tester, 'Bakım aralığı (gün)', '');
    await tap(tester, find.text('Kaydet'));
    expect(bodies(app, 'PUT'), [
      {
        'name': 'Telefon',
        'specType': 'NETWORK',
        'maintenanceIntervalDays': null,
      },
    ]);
  });

  testWidgets('T12 bakım aralığı pozitif tam sayıdır (FR-56, NFR-03)', (
    tester,
  ) async {
    await open(tester, '/categories/1/edit');
    for (final (text, message) in const [
      ('0', 'Bakım aralığı pozitif olmalı'),
      ('-5', 'Bakım aralığı pozitif olmalı'),
      ('1,5', 'Geçerli bir sayı girin'),
      ('abc', 'Geçerli bir sayı girin'),
    ]) {
      await _type(tester, 'Bakım aralığı (gün)', text);
      await tap(tester, find.text('Kaydet'));
      expect(find.text(message), findsOneWidget, reason: text);
    }
  });

  for (final message in [
    _duplicate,
    'Kategoride cihaz varken teknik özellik türü değiştirilemez',
  ]) {
    testWidgets('T12 409 formda yazar, girilenler kalır: $message (FR-56, '
        'AC-17)', (tester) async {
      await open(
        tester,
        '/categories/5/edit',
        responses: {'$_api/5': failure(409, message)},
      );
      await _type(tester, 'Ad *', 'Tablet');
      await tap(tester, find.text('Kaydet'));
      expect(find.text(message), findsOneWidget);
      expect(find.text('Tablet'), findsOneWidget);
      // Düzeltmeye başlayınca hata kalkar.
      await _type(tester, 'Ad *', 'Tabletler');
      expect(find.text(message), findsNothing);
    });
  }

  testWidgets('T12 yeni kayıtta ağ hatası "oluşmuş olabilir" der (NFR-04)', (
    tester,
  ) async {
    final app = await open(tester, '/categories/new');
    await _type(tester, 'Ad *', 'Tarayıcı');
    await tap(tester, find.widgetWithText(ChoiceChip, 'Yok'));
    app.responses[_api] = networkError;
    await tap(tester, find.widgetWithText(FilledButton, 'Kategori ekle'));
    expect(find.textContaining(_mayBeSaved), findsOneWidget);
    expect(find.text('Tarayıcı'), findsOneWidget);
  });

  testWidgets('T12 düzenlemede ağ hatası yalnızca hatayı yazar (NFR-04)', (
    tester,
  ) async {
    await open(
      tester,
      '/categories/1/edit',
      responses: {'$_api/1': networkError},
    );
    await tap(tester, find.text('Kaydet'));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(find.textContaining(_mayBeSaved), findsNothing);
  });

  testWidgets('T12 olmayan kategori: "Kategori bulunamadı", "Geri dön" '
      '(NFR-01)', (tester) async {
    await open(tester, '/categories/99/edit');
    expect(find.text('Kategori bulunamadı'), findsOneWidget);
    await tap(tester, find.text('Geri dön'));
    expect(title('Kategoriler'), findsOneWidget);
  });

  testWidgets('T12 form yüklenemezse "Tekrar dene" (NFR-01)', (tester) async {
    final app = await open(
      tester,
      '/categories/1/edit',
      responses: {_api: networkError},
    );
    app.responses[_api] = ok(categoriesJson());
    await tap(tester, find.text('Tekrar dene').last);
    expect(_field('Ad *'), findsOneWidget);
  });

  testWidgets('T12 kaydedilmemiş değişiklik çıkışta sorar (FR-56)', (
    tester,
  ) async {
    await open(tester, '/categories/1/edit');
    await _type(tester, 'Ad *', 'Tarayıcı');
    await tap(tester, find.byTooltip('Geri'));
    expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(find.text('Tarayıcı'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    await tap(tester, find.text('Çık'));
    expect(title('Kategoriler'), findsOneWidget);
  });

  for (final size in checkedSizes) {
    for (final location in ['/categories', '/categories/new']) {
      testWidgets('T19 $location ${size.width.toInt()} dp, %130 yazı: taşma '
          'yok (NFR-05)', (tester) async {
        await open(tester, location, size: size, textScale: 1.3);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
