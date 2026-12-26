import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_theme.dart';

import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _detail = '/v1/assets/1';
const _timeline = '/v1/assets/1/timeline';
const _locations = '/v1/assets/1/locations';

Finder _button() => find.widgetWithText(OutlinedButton, 'Konum değiştir');
Finder _field(String label) => find.widgetWithText(TextFormField, label);
Finder _save() => find.widgetWithText(FilledButton, 'Kaydet');

void main() {
  testWidgets('T10 yaşam döngüsü yetkili rollerde görünür (FR-21)', (
    tester,
  ) async {
    for (final role in ['ADMIN', 'IT_STAFF']) {
      await openAt(tester, role, '/assets/1');
      expect(find.text('Yaşam döngüsü'), findsOneWidget);
      expect(find.text('Konum değişti'), findsOneWidget);
      expect(find.text('A Blok / 2 / 201'), findsOneWidget);
      expect(find.text('Kaydedildi'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T10 EMPLOYEE yaşam döngüsü ve konum düğmesi görmez, istek de '
      'gitmez (FR-20, FR-21, R14)', (tester) async {
    final app = await openAt(
      tester,
      'EMPLOYEE',
      '/assets/1',
      responses: {_detail: ok(employeeAssetDetailJson())},
    );
    await pullDown(tester, find.text('Dell Latitude 5440'));
    expect(find.text('Yaşam döngüsü'), findsNothing);
    expect(_button(), findsNothing);
    expect(app.requests, isNot(contains(_timeline)));
  });

  testWidgets('T10 yaşam döngüsü hatası sayfayı bozmaz (FR-21, NFR-01)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_timeline: networkError},
    );
    expect(find.text('Genel'), findsOneWidget);
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_timeline] = ok([assetEventJson('CREATED')]);
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(app.requestCount(_detail), 1);
  });

  testWidgets('T10 IT_STAFF konum düğmesi görmez (FR-20, R14)', (tester) async {
    await openAt(tester, 'IT_STAFF', '/assets/1');
    expect(find.text('Konum'), findsOneWidget);
    expect(_button(), findsNothing);
  });

  testWidgets('T10 emekli cihazda konum düğmesi kapalı (FR-20)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {
        _detail: ok({...assetDetailJson(), 'status': 'RETIRED'}),
      },
    );
    expect(tester.widget<OutlinedButton>(_button()).onPressed, isNull);
    expect(find.text('Emekli cihazın konumu değiştirilemez'), findsOneWidget);
  });

  testWidgets('T10 bina boşken istek gitmez; kaydedince detay ve yaşam döngüsü '
      'yenilenir (FR-20, FR-21)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_locations: ok(<Object>[])},
    );
    await tap(tester, _button());
    await tester.enterText(_field('Oda'), '305');
    await tap(tester, _save());
    expect(find.text('Bina zorunludur'), findsOneWidget);
    expect(app.requestCount(_locations), 0);

    await tester.enterText(_field('Bina *'), 'B Blok');
    app.responses[_detail] = ok({
      ...assetDetailJson(),
      'currentLocation': {
        ...assetDetailJson()['currentLocation'] as Map<String, dynamic>,
        'building': 'B Blok',
      },
    });
    app.responses[_timeline] = ok([
      assetEventJson('LOCATION', subject: 'B Blok / 305'),
    ]);
    await tap(tester, _save());
    expect(app.lastTo(_locations).data, {
      'building': 'B Blok',
      'floor': null,
      'room': '305',
      'note': null,
    });
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('B Blok'), findsOneWidget);
    expect(find.text('B Blok / 305'), findsOneWidget);
    expect(find.widgetWithText(SnackBar, 'Kaydedildi'), findsOneWidget);
  });

  testWidgets('T10 kaydederken diyalog kapanmaz, tek istek gider (FR-20)', (
    tester,
  ) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_locations: () => pending.future},
    );
    await tap(tester, _button());
    await tester.enterText(_field('Bina *'), 'B Blok');
    await tester.tap(_save());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AlertDialog), findsOneWidget);
    pending.complete(await ok(<Object>[])());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(app.requestCount(_locations), 1);
  });

  testWidgets('T10 konum: ağ hatasında form kalır, 409\'da detay yenilenir '
      '(FR-20, NFR-01)', (tester) async {
    const message = 'Emekliye ayrılmış cihazın konumu değiştirilemez';
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_locations: networkError},
    );
    await tap(tester, _button());
    await tester.enterText(_field('Bina *'), 'B Blok');
    await tap(tester, _save());
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(find.text('B Blok'), findsOneWidget);

    app.responses[_locations] = failure(409, message);
    app.responses[_detail] = ok({...assetDetailJson(), 'status': 'RETIRED'});
    await tap(tester, _save());
    expect(find.widgetWithText(AlertDialog, message), findsOneWidget);
    await tap(tester, find.text('Kapat'));
    expect(find.text('Emekli'), findsOneWidget);
  });

  testWidgets('T14 konum formu yatayda ve %130 yazıda taşmaz (NFR-05)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      size: const Size(640, 360),
      textScale: 1.3,
    );
    await tap(tester, _button());
    expect(tester.takeException(), isNull);
  });

  testWidgets('T14 konum kutusu başlığı kadar daralmaz, izin verilen genişliği '
      'kullanır (FR-20, NFR-05)', (tester) async {
    // Telefon genişliğinde test yazı tipi başlığı zaten geniş çizer; fark geniş ekranda görülür.
    await openAt(tester, 'ADMIN', '/assets/1', size: const Size(800, 900));
    await tap(tester, _button());
    // İç boşluk iki yanda 24 dp.
    expect(
      tester.getSize(_field('Bina *')).width,
      AppSizes.maxDialogWidth - 48,
    );
  });
}
