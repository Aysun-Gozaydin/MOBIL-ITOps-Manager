import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _all = '/v1/assets';
const _mine = '/v1/assets/my';

List<Map<String, dynamic>> _assets(int from, int to) => [
  for (var id = from; id <= to; id++) assetListItemJson(id: id, tag: 'A-$id'),
];

void main() {
  testWidgets('T08 liste satırı: ad, etiket, sahibi, durum, toplam (FR-13)', (
    tester,
  ) async {
    await openAt(tester, 'IT_STAFF', '/assets');
    expect(title('Cihazlar'), findsOneWidget);
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
    expect(find.textContaining('A-0001 · Dizüstü Bilgisayar'), findsOneWidget);
    expect(find.textContaining('Deneme Kişi'), findsOneWidget);
    expect(find.text('Zimmetli'), findsOneWidget);
    expect(find.text('1 cihaz (emekliler dahil)'), findsOneWidget);
  });

  testWidgets('T08 yükleniyor durumu (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {_all: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    // Arama kutusu beklerken de yerindedir.
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('T08 hata ve "Tekrar dene" (NFR-01, AC-14)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {_all: networkError},
    );
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_all] = ok(pageJson(_assets(1, 1)));
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
  });

  testWidgets('T08 hiç cihaz yok (NFR-01)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {_all: ok(pageJson([], total: 0, totalPages: 0))},
    );
    expect(find.text('Henüz cihaz yok'), findsOneWidget);
    expect(find.text('Filtreleri temizle'), findsNothing);
  });

  testWidgets('T08 arama sonucu boşsa filtreler temizlenebilir (FR-15)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    app.responses[_all] = ok(pageJson([], total: 0, totalPages: 0));
    await tester.enterText(find.byType(TextField), 'yok');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.lastTo(_all).queryParameters['q'], 'yok');
    expect(find.text('Aramanızla eşleşen kayıt yok'), findsOneWidget);

    app.responses[_all] = ok(pageJson(_assets(1, 1)));
    await tap(tester, find.text('Filtreleri temizle'));
    expect(app.lastTo(_all).queryParameters.containsKey('q'), isFalse);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
  });

  testWidgets('T08 durum ve kategori filtresi birlikte seçilir, tek tek '
      'kaldırılır (FR-15)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    await tap(tester, find.widgetWithText(InputChip, 'Durum'));
    await tap(tester, find.widgetWithText(ListTile, 'Arızalı'));
    await tap(tester, find.widgetWithText(InputChip, 'Kategori'));
    await tap(tester, find.widgetWithText(ListTile, 'Monitör'));
    expect(app.lastTo(_all).queryParameters, {
      'page': 0,
      'size': 20,
      'status': 'FAULTY',
      'categoryId': 4,
    });
    expect(find.text('Durum: Arızalı'), findsOneWidget);
    expect(find.text('Kategori: Monitör'), findsOneWidget);
    expect(find.text('1 cihaz'), findsOneWidget);

    await tap(tester, find.byTooltip('Durum filtresini kaldır'));
    expect(app.lastTo(_all).queryParameters, {
      'page': 0,
      'size': 20,
      'categoryId': 4,
    });
  });

  testWidgets('T08 kaydırınca sonraki sayfa gelir; hatası listenin altında '
      '(FR-13, NFR-09)', (tester) async {
    var fails = true;
    final responses = <String, Future<ResponseBody> Function()>{
      _all: ok(pageJson(_assets(1, 20), total: 25, totalPages: 2)),
    };
    final app = await openAt(tester, 'ADMIN', '/assets', responses: responses);
    expect(app.requestCount(_all), 1);
    app.responses[_all] = () async => fails
        ? await networkError()
        : await ok(
            pageJson(_assets(21, 25), page: 1, total: 25, totalPages: 2),
          )();

    await tester.scrollUntilVisible(
      find.text('Tekrar dene'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(app.lastTo(_all).queryParameters['page'], 1);
    expect(app.requestCount(_all), 2);
    expect(find.textContaining('A-20'), findsOneWidget);

    fails = false;
    await tap(tester, find.text('Tekrar dene'));
    await tester.scrollUntilVisible(
      find.textContaining('A-25'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(app.requestCount(_all), 3);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('T08 yenileme hatasında liste kalır, SnackBar çıkar (NFR-02)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    app.responses[_all] = networkError;
    await pullDown(tester, find.text('Dell Latitude 5440'));
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
    expect(
      find.widgetWithText(SnackBar, AppErrorMessages.network),
      findsOneWidget,
    );
  });

  testWidgets('T08 kategoriler gelmezse liste yine çalışır (FR-15)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {'/v1/asset-categories': networkError},
    );
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Kategori'), findsNothing);
  });

  testWidgets('T09 "Cihazlarım": yalnızca kendi ucu, arama ve filtre yok '
      '(FR-14)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/assets');
    expect(title('Cihazlarım'), findsOneWidget);
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
    expect(app.requests, contains(_mine));
    expect(app.requests, isNot(contains(_all)));
    expect(app.requests, isNot(contains('/v1/asset-categories')));
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(InputChip), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('T09 zimmetli cihazı olmayan çalışan (FR-14, NFR-01)', (
    tester,
  ) async {
    await openAt(tester, 'EMPLOYEE', '/assets', responses: {_mine: ok([])});
    expect(find.text('Üzerinize zimmetli cihaz yok'), findsOneWidget);
  });

  for (final size in const [
    Size(360, 640),
    Size(599, 800),
    Size(600, 800),
    Size(800, 1000),
    Size(640, 360),
  ]) {
    testWidgets('T14 liste ${size.width.toInt()}×${size.height.toInt()} dp ve '
        '%130 yazıda taşmaz (NFR-05)', (tester) async {
      await openAt(tester, 'ADMIN', '/assets', size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(AppListRow).first).width,
        lessThanOrEqualTo(720),
      );
    });
  }

  testWidgets('T14 yatayda klavye açıkken boş sonuç taşmaz (NFR-05)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets',
      size: const Size(640, 360),
      textScale: 1.3,
    );
    app.responses[_all] = ok(pageJson([], total: 0, totalPages: 0));
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.enterText(find.byType(TextField), 'yok');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('T08 aramadan cihaza girip dönünce klavye kendiliğinden açılmaz '
      '(FR-15)', (tester) async {
    await openAt(tester, 'ADMIN', '/assets');
    await tester.enterText(find.byType(TextField), 'dell');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tap(tester, find.text('Dell Latitude 5440'));
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Cihazlar'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    // Cihaz ekle ve okutmadan dönünce de (emülatörde bulundu).
    for (final button in [
      find.text('Cihaz ekle'),
      find.byTooltip('QR / barkod okut'),
    ]) {
      await tester.showKeyboard(find.byType(TextField));
      await tap(tester, button);
      await tap(tester, find.byTooltip('Geri'));
      expect(tester.testTextInput.isVisible, isFalse);
    }
  });
}
