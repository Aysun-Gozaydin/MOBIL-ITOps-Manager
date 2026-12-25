import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/camera_code_reader.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../fakes/fake_code_reader.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _all = '/v1/assets';
const _mine = '/v1/assets/my';

Finder _camera() => find.byType(FakeCodeReader);

void _read(WidgetTester tester, String code) =>
    tester.widget<FakeCodeReader>(_camera()).onCode(code);

Future<AppHarness> _open(
  WidgetTester tester,
  String role, {
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  final app = await openAt(
    tester,
    role,
    '/assets',
    size: size,
    textScale: textScale,
  );
  await tap(tester, find.byTooltip('QR / barkod okut'));
  app.requests.clear();
  return app;
}

Future<void> _type(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextFormField), code);
  await tap(tester, find.text('Cihazı bul'));
}

void main() {
  testWidgets('T16 okunan cihaz açılır, geri tuşu listeye döner (FR-62)', (
    tester,
  ) async {
    await _open(tester, 'IT_STAFF');
    _read(tester, 'a-0001');
    await tester.pumpAndSettle();
    expect(title('A-0001'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Cihazlar'), findsOneWidget);
  });

  testWidgets('T16 art arda gelen kod tek istek gönderir, kamera kapanır '
      '(FR-62)', (tester) async {
    final app = await _open(tester, 'ADMIN');
    final pending = Completer<ResponseBody>();
    app.responses[_all] = () => pending.future;
    final onCode = tester.widget<FakeCodeReader>(_camera()).onCode;
    onCode('A-0001');
    onCode('A-0001');
    onCode('B-2');
    await tester.pump();
    onCode('A-0001');
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.requestCount(_all), 1);
    expect(_camera(), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.complete(await ok(pageJson([assetListItemJson()]))());
    await tester.pumpAndSettle();
    expect(app.requestCount('/v1/assets/1'), 1);
  });

  testWidgets('T16 bulunamadı: kod yazar, "Yeniden okut" kamerayı açar '
      '(FR-62)', (tester) async {
    await _open(tester, 'ADMIN');
    _read(tester, 'YOK-1');
    await tester.pumpAndSettle();
    expect(find.text('Bu koda ait cihaz bulunamadı\nYOK-1'), findsOneWidget);
    expect(_camera(), findsNothing);
    await tap(tester, find.text('Yeniden okut'));
    expect(_camera(), findsOneWidget);
  });

  testWidgets('T16 EMPLOYEE yalnızca kendi cihazlarında arar (FR-62, R14)', (
    tester,
  ) async {
    final app = await _open(tester, 'EMPLOYEE');
    _read(tester, 'A-0002');
    await tester.pumpAndSettle();
    expect(
      find.text('Üzerinize zimmetli cihazlar arasında bu kod yok\nA-0002'),
      findsOneWidget,
    );
    expect(app.requests, [_mine]);
  });

  testWidgets('T16 arama hatasında "Tekrar dene" aynı kodu arar (NFR-01)', (
    tester,
  ) async {
    final app = await _open(tester, 'ADMIN');
    app.responses[_all] = networkError;
    _read(tester, 'A-0001');
    await tester.pumpAndSettle();
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_all] = ok(pageJson([assetListItemJson()]));
    await tap(tester, find.text('Tekrar dene'));
    expect(title('A-0001'), findsOneWidget);
  });

  testWidgets('T16 kod elle yazılır; boş ve uzun kodda istek gitmez (FR-62)', (
    tester,
  ) async {
    final app = await _open(tester, 'ADMIN');
    await _type(tester, '  ');
    expect(find.text('Kod zorunludur'), findsOneWidget);
    await _type(tester, 'a' * 101);
    expect(find.text('Kod en fazla 100 karakter'), findsOneWidget);
    expect(app.requests, isEmpty);
    await _type(tester, 'SN-DL-0001');
    expect(title('A-0001'), findsOneWidget);
  });

  testWidgets('T16 kamera izni yoksa açıklama yazar (FR-62, AC-16)', (
    tester,
  ) async {
    expect(
      cameraErrorMessage(MobileScannerErrorCode.permissionDenied),
      'Kamera izni verilmedi. İzni telefonun ayarlarından açabilir veya kodu '
      'elle yazabilirsiniz.',
    );
    expect(
      cameraErrorMessage(MobileScannerErrorCode.unsupported),
      'Kamera açılamadı. Kodu elle yazabilirsiniz.',
    );
  });

  for (final size in const [Size(360, 640), Size(800, 1000), Size(640, 360)]) {
    testWidgets('T14 okutma ${size.width.toInt()}×${size.height.toInt()} dp ve '
        '%130 yazıda taşmaz (NFR-05)', (tester) async {
      await _open(tester, 'EMPLOYEE', size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_camera()).width, lessThanOrEqualTo(560));
      _read(tester, 'YOK-1');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Yeniden okut'), findsOneWidget);
    });
  }
}
