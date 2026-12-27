import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _detail = '/v1/assets/1';
const _costs = 'Satın alma ve maliyet';

void main() {
  for (final role in ['ADMIN', 'IT_STAFF']) {
    testWidgets('T10 $role bütün bölümleri görür (FR-16)', (tester) async {
      await openAt(tester, role, '/assets/1');
      expect(title('A-0001'), findsOneWidget);
      for (final text in [
        'Dell Latitude 5440',
        'Genel',
        'Teknik özellik',
        'Dizüstü',
        '16 GB',
        'Zimmet',
        'Deneme Kişi',
        'Bekliyor',
        'Konum',
        'A Blok',
        'Garanti',
        'Garantili',
        '20.11.2027',
        '330 gün',
        _costs,
        '38.500,50 ₺',
        'INV-2025-0101',
        '1.250,00 ₺',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(NavigationBar), findsNothing);
    });
  }

  testWidgets('T10 EMPLOYEE satın alma ve maliyet bölümünü görmez (FR-16)', (
    tester,
  ) async {
    await openAt(
      tester,
      'EMPLOYEE',
      '/assets/1',
      responses: {_detail: ok(employeeAssetDetailJson())},
    );
    expect(find.text('Dell Latitude 5440'), findsOneWidget);
    expect(find.text('Çantasıyla verildi'), findsOneWidget);
    expect(find.text(_costs), findsNothing);
    expect(find.textContaining('₺'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('T10 boş bölümler açıklama yazar (FR-16)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {
        _detail: ok({
          ...assetDetailJson(),
          'specs': <String, dynamic>{},
          'currentLocation': null,
          'holderEmployeeId': null,
          'holderName': null,
          'activeAssignmentId': null,
          'assignedAt': null,
          'status': 'AVAILABLE',
          'warrantyDaysLeft': -12,
          'warrantyState': 'EXPIRED',
        }),
      },
    );
    expect(find.text('Teknik özellik girilmemiş'), findsOneWidget);
    expect(find.text('Konum girilmemiş'), findsOneWidget);
    expect(find.text('Kimseye zimmetli değil'), findsOneWidget);
    expect(find.text('Teslim onayı'), findsNothing);
    expect(find.text('12 gün önce bitti'), findsOneWidget);
  });

  testWidgets('T10 yükleniyor ve ağ hatası (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_detail: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    app.responses[_detail] = ok(assetDetailJson());
    pending.completeError(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Genel'), findsOneWidget);
  });

  testWidgets('T12 başkasının cihazı 403: neden yazar, "Geri dön" götürür '
      '(FR-16, FR-45, R14)', (tester) async {
    await openAt(
      tester,
      'EMPLOYEE',
      '/assets/1',
      responses: {_detail: failure(403, 'Yalnızca size zimmetli')},
    );
    expect(find.text('Bu cihaz şu anda size zimmetli değil.'), findsOneWidget);
    expect(find.text('Genel'), findsNothing);
    expect(find.text('Tekrar dene'), findsNothing);
    await tap(tester, find.text('Geri dön'));
    expect(title('Cihazlarım'), findsOneWidget);
  });

  testWidgets('T10 olmayan cihaz 404, "Geri dön" listeye götürür (FR-16)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_detail: failure(404, 'Cihaz bulunamadı: 1')},
    );
    expect(find.text(AppErrorMessages.notFound), findsOneWidget);
    await tap(tester, find.text('Geri dön'));
    expect(title('Cihazlar'), findsOneWidget);
  });

  testWidgets('T10 listeden detay açılır, geri listeye döner (R06)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    await tap(tester, find.text('Dell Latitude 5440'));
    expect(title('A-0001'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Cihazlar'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    // Geri dönünce liste durumunu korur, yeniden yüklenmez.
    expect(app.requestCount('/v1/assets'), 1);
  });

  testWidgets('T10 yenileme hatasında bilgi ekranda kalır (NFR-02)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/assets/1');
    app.responses[_detail] = networkError;
    await pullDown(tester, find.text('Dell Latitude 5440'));
    expect(find.text('Genel'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  for (final (size, columns) in const [
    (Size(360, 640), 1),
    (Size(599, 800), 1),
    (Size(600, 800), 2),
    (Size(800, 1000), 2),
    (Size(640, 360), 2),
  ]) {
    testWidgets('T14 detay ${size.width.toInt()}×${size.height.toInt()} dp ve '
        '%130 yazı: $columns sütun, taşma yok (NFR-05)', (tester) async {
      await openAt(tester, 'ADMIN', '/assets/1', size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      final general = tester.getTopLeft(find.text('Genel'));
      final assignment = tester.getTopLeft(find.text('Zimmet'));
      expect(assignment.dx > general.dx, columns == 2);
    });
  }
}
