import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _assets = '/v1/assets';
const _detail = '/v1/assets/1';

/// [label] alanı; zorunlu alanın yıldızı yazılmaz.
Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField &&
      (w.decoration?.labelText == label ||
          w.decoration?.labelText == '$label *'),
);

Finder _dropdown(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is DropdownButtonFormField),
);

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pump();
}

Future<void> _choose(WidgetTester tester, String label, String option) async {
  await tap(tester, _dropdown(label));
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) => tap(tester, find.text('Kaydet'));

List<RequestOptions> _writes(AppHarness app) =>
    app.sent.where((r) => r.method != 'GET').toList();

/// `/v1/assets` hem listenin hem eklemenin adresidir: yalnızca POST'a [answer] döner.
void _onCreate(AppHarness app, Future<ResponseBody> Function() answer) {
  final list = app.responses[_assets]!;
  app.responses[_assets] = () =>
      app.sent.last.method == 'POST' ? answer() : list();
}

Future<void> _fillRequired(WidgetTester tester) async {
  await _type(tester, 'Demirbaş etiketi', ' MOB-1 ');
  await _choose(tester, 'Kategori *', 'Monitör');
  await _type(tester, 'Marka', 'LG');
  await _type(tester, 'Model', '27UP');
}

void main() {
  testWidgets('T11 zorunlu alanlar boşken istek gitmez (FR-17, NFR-03)', (
    tester,
  ) async {
    final app = await openAt(tester, 'IT_STAFF', '/assets/new');
    await _save(tester);
    for (final message in [
      'Demirbaş etiketi zorunludur',
      'Kategori zorunludur',
      'Marka zorunludur',
      'Model zorunludur',
    ]) {
      expect(find.text(message), findsOneWidget, reason: message);
    }
    expect(_writes(app), isEmpty);
  });

  testWidgets('T11 teknik alanlar kategoriye göre değişir (FR-17)', (
    tester,
  ) async {
    await openAt(tester, 'ADMIN', '/assets/new');
    expect(find.text('Teknik özellik'), findsNothing);
    await _choose(tester, 'Kategori *', 'Dizüstü Bilgisayar');
    expect(_field('RAM'), findsOneWidget);
    await _type(tester, 'RAM', '16');
    // Bir teknik alan dolunca türü de zorunlu olur (iş kuralı 7).
    await _save(tester);
    expect(find.text('Bilgisayar türü zorunludur'), findsOneWidget);

    await _choose(tester, 'Kategori *', 'Monitör');
    expect(_field('RAM'), findsNothing);
    expect(_field('Ekran boyutu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('T11 ekleme: doğru gövde gider, detay açılır, liste yenilenir '
      '(FR-17)', (tester) async {
    final app = await openAt(tester, 'IT_STAFF', '/assets');
    await tap(tester, find.text('Cihaz ekle'));
    await _fillRequired(tester);
    await _type(tester, 'Fiyat', '1250,50');
    await _type(tester, 'Ekran boyutu', '27,5');
    _onCreate(app, ok(assetDetailJson()));
    final listRequests = app.sent.where((r) => r.method == 'GET').length;
    await _save(tester);

    final request = _writes(app).single;
    expect(request.path, _assets);
    expect(request.data, {
      'categoryId': 4,
      'assetTag': 'MOB-1',
      'departmentId': null,
      'purchaseId': null,
      'brand': 'LG',
      'model': '27UP',
      'serialNumber': null,
      'purchasePrice': 1250.5,
      'warrantyStartDate': null,
      'warrantyEndDate': null,
      'physicalCondition': 'GOOD',
      'notes': null,
      'specs': {'screenSizeInch': 27.5},
    });
    expect(find.widgetWithText(SnackBar, 'Kaydedildi'), findsOneWidget);
    expect(title('A-0001'), findsOneWidget);
    expect(
      app.sent.where((r) => r.method == 'GET').length,
      greaterThan(listRequests),
    );
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Cihazlar'), findsOneWidget);
  });

  testWidgets('T11 409: diyalog çıkar, girilenler kalır (FR-17)', (
    tester,
  ) async {
    const message = 'Bu demirbaş etiketi başka bir cihazda kullanılıyor';
    final app = await openAt(tester, 'ADMIN', '/assets/new');
    await _fillRequired(tester);
    _onCreate(app, failure(409, message));
    await _save(tester);
    expect(find.widgetWithText(AlertDialog, message), findsOneWidget);
    await tap(tester, find.text('Kapat'));
    expect(title('Cihaz ekle'), findsOneWidget);
    expect(find.text('LG'), findsOneWidget);
    expect(find.text('Monitör'), findsOneWidget);
  });

  testWidgets('T11 backend alan hatası alanın altında, düzeltince kalkar '
      '(NFR-03)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assets/new');
    await _fillRequired(tester);
    _onCreate(
      app,
      () => jsonResponseWithFields({'specs.resolution': 'Çözünürlük hatalı'}),
    );
    await _save(tester);
    expect(find.text('Çözünürlük hatalı'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await _type(tester, 'Çözünürlük', '4K');
    await tester.pump();
    expect(find.text('Çözünürlük hatalı'), findsNothing);
  });

  testWidgets('T11 ağ hatasında SnackBar, girilenler kalır (NFR-01)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets/new');
    await _fillRequired(tester);
    _onCreate(app, networkError);
    await _save(tester);
    expect(
      find.widgetWithText(SnackBar, AppErrorMessages.network),
      findsOneWidget,
    );
    expect(find.text('LG'), findsOneWidget);
  });

  testWidgets('T11 çift dokunma tek istek gönderir (FR-17)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assets/new');
    await _fillRequired(tester);
    final pending = Completer<ResponseBody>();
    _onCreate(app, () => pending.future);
    final button = find.widgetWithText(FilledButton, 'Kaydet');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_writes(app), hasLength(1));
    pending.complete(await ok(assetDetailJson())());
    await tester.pumpAndSettle();
    expect(_writes(app), hasLength(1));
  });

  testWidgets('T11 düzenleme: kategori değişmez, fatura bağı korunur, detay '
      'güncellenir (FR-18)', (tester) async {
    final app = await openAt(tester, 'IT_STAFF', _detail.substring(3));
    await tap(tester, find.byTooltip('Düzenle'));
    expect(title('Cihazı düzenle'), findsOneWidget);
    expect(find.text('Kategori sonradan değiştirilemez'), findsOneWidget);
    expect(find.text('38500,5'), findsOneWidget);
    await _type(tester, 'Model', 'Latitude 7440');
    app.responses[_detail] = ok({
      ...assetDetailJson(),
      'model': 'Latitude 7440',
    });
    await _save(tester);

    final request = _writes(app).single;
    expect(request.method, 'PUT');
    expect(request.data, {
      'assetTag': 'A-0001',
      'departmentId': null,
      'purchaseId': 42,
      'brand': 'Dell',
      'model': 'Latitude 7440',
      'serialNumber': 'SN-DL-0001',
      'purchasePrice': 38500.5,
      'warrantyStartDate': '2025-11-20',
      'warrantyEndDate': '2027-11-20',
      'physicalCondition': 'GOOD',
      'notes': 'Çantasıyla verildi',
      'specs': {'computerKind': 'LAPTOP', 'cpu': 'i5', 'ramGb': 16},
    });
    expect(title('A-0001'), findsOneWidget);
    expect(find.text('Dell Latitude 7440'), findsOneWidget);
  });

  testWidgets('T11 sahibi olan cihaz bakımdayken de departman kapalı (FR-18)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1/edit',
      responses: {
        _detail: ok({...assetDetailJson(), 'status': 'IN_MAINTENANCE'}),
      },
    );
    expect(find.textContaining('önce iade alınmalı'), findsOneWidget);
    await tap(tester, _dropdown('Ortak kullanan departman'));
    expect(find.text('Muhasebe'), findsNothing);
  });

  testWidgets('T11 pasif mevcut departman listede kalır (FR-18)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1/edit',
      responses: {
        _detail: ok({
          ...assetDetailJson(),
          'activeAssignmentId': null,
          'holderName': null,
          'departmentId': 9,
          'departmentName': 'Arşiv',
          'status': 'AVAILABLE',
        }),
      },
    );
    expect(find.text('Arşiv (pasif)'), findsOneWidget);
    await _save(tester);
    expect((_writes(app).single.data as Map)['departmentId'], 9);
  });

  testWidgets('T11 garanti tarihi temizlenince çift kuralı çalışır (FR-18)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets/1/edit');
    await tap(tester, find.byTooltip('Garanti başlangıcı tarihini temizle'));
    await _save(tester);
    expect(find.textContaining('birlikte girilmeli'), findsOneWidget);
    expect(_writes(app), isEmpty);
    await tap(tester, find.byTooltip('Garanti bitişi tarihini temizle'));
    await _save(tester);
    expect((_writes(app).single.data as Map)['warrantyEndDate'], isNull);
  });

  testWidgets('T11 tarih takvimden seçilir (FR-17)', (tester) async {
    await openAt(tester, 'ADMIN', '/assets/1/edit');
    await tap(tester, find.text('20.11.2027'));
    await tap(tester, find.text('25'));
    await tap(tester, find.text('Tamam'));
    expect(find.text('25.11.2027'), findsOneWidget);
  });

  testWidgets('T11 kaydetmeden çıkma onayı (FR-17)', (tester) async {
    await openAt(tester, 'ADMIN', '/assets/new');
    await _type(tester, 'Marka', 'LG');
    await tap(tester, find.byTooltip('Geri'));
    expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(find.text('LG'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    await tap(tester, find.text('Çık'));
    expect(title('Cihazlar'), findsOneWidget);
  });

  testWidgets('T11 değişiklik yoksa sormadan çıkılır (FR-17)', (tester) async {
    await openAt(tester, 'ADMIN', '/assets/new');
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Cihazlar'), findsOneWidget);
  });

  testWidgets('T11 seçim listeleri gelmezse hata ve "Tekrar dene" (NFR-01)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/new',
      responses: {'/v1/departments': networkError},
    );
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses['/v1/departments'] = ok(<Object>[]);
    await tap(tester, find.text('Tekrar dene'));
    expect(_field('Marka'), findsOneWidget);
  });

  testWidgets('T11 kategori yoksa açıklama (NFR-01)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/new',
      responses: {'/v1/asset-categories': ok(<Object>[])},
    );
    expect(find.text('Önce kategori tanımlanmalı'), findsOneWidget);
  });

  for (final size in const [
    Size(360, 640),
    Size(599, 800),
    Size(600, 800),
    Size(800, 1000),
    Size(640, 360),
  ]) {
    testWidgets('T14 form ${size.width.toInt()}×${size.height.toInt()} dp ve '
        '%130 yazıda taşmaz (NFR-05)', (tester) async {
      await openAt(
        tester,
        'ADMIN',
        '/assets/1/edit',
        size: size,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_field('Marka')).width, lessThanOrEqualTo(560));
    });
  }
}
