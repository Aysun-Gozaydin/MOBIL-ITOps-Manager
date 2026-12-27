import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/widgets/action_bar.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_assignments.dart';
import 'asset_test_helpers.dart';

const _detail = '/v1/assets/1';
const _assignment = '/v1/assignments/15';

Map<String, dynamic> _asset(String status, {bool isShared = false}) => {
  ...assetDetailJson(),
  'status': status,
  if (status != 'ASSIGNED') ...{
    'holderEmployeeId': null,
    'holderName': null,
    'activeAssignmentId': null,
    'assignedAt': null,
  },
  if (isShared) ...{'departmentId': 3, 'departmentName': 'Muhasebe'},
};

/// T16: docs/modules/assignments.md "Diğer ekranlardaki bağlantılar" (K11, R14).
void main() {
  Finder inBar(String text) =>
      find.descendant(of: find.byType(ActionBar), matching: find.text(text));

  const reason = 'Zimmetli cihazın durumu, iade alınınca değişir';

  for (final (name, asset, primary, secondary) in [
    ('müsait', _asset('AVAILABLE'), 'Zimmetle', 'İşlemler'),
    (
      'müsait, ortak',
      _asset('AVAILABLE', isShared: true),
      'Durumu değiştir',
      'Düzenle',
    ),
    ('zimmetli', _asset('ASSIGNED'), 'İade al', 'Düzenle'),
    ('arızalı', _asset('FAULTY'), 'Durumu değiştir', 'Düzenle'),
    (
      'bakımda',
      _asset('IN_MAINTENANCE'),
      'Durum, bakım kaydı kapatılınca değişir',
      'Düzenle',
    ),
    (
      'emekli',
      _asset('RETIRED'),
      'Emekli cihazın durumu değiştirilemez',
      'Düzenle',
    ),
  ]) {
    testWidgets('T16 çubuk: $name cihaz', (tester) async {
      for (final role in ['ADMIN', 'IT_STAFF']) {
        await openAt(
          tester,
          role,
          '/assets/1',
          responses: {_detail: ok(asset)},
        );
        expect(inBar(primary), findsOneWidget);
        expect(inBar(secondary), findsOneWidget);
        expect(
          find.text(reason),
          name == 'zimmetli' ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('T16 "İşlemler": düzenle ve durumu değiştir (FR-18, FR-19)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_detail: ok(_asset('AVAILABLE'))},
    );
    await tap(tester, find.text('İşlemler'));
    expect(find.widgetWithText(ListTile, 'Durumu değiştir'), findsOneWidget);
    await tap(tester, find.widgetWithText(ListTile, 'Düzenle'));
    expect(title('Cihazı düzenle'), findsOneWidget);
  });

  testWidgets('T16 "Zimmet detayını aç" üç rolde; zimmetsiz cihazda yok; '
      'çalışan iade düğmesi ve durum açıklaması görmez (FR-23)', (
    tester,
  ) async {
    for (final role in ['ADMIN', 'IT_STAFF', 'EMPLOYEE']) {
      await openAt(
        tester,
        role,
        '/assets/1',
        responses: {
          _detail: ok(
            role == 'EMPLOYEE' ? employeeAssetDetailJson() : assetDetailJson(),
          ),
          _assignment: ok(assignmentJson(id: 15)),
        },
      );
      if (role == 'EMPLOYEE') {
        expect(find.text('İade al'), findsNothing);
        expect(find.text(reason), findsNothing);
      }
      await tap(tester, find.text('Zimmet detayını aç'));
      expect(title('Zimmet #15'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    await openAt(
      tester,
      'ADMIN',
      '/assets/1',
      responses: {_detail: ok(_asset('AVAILABLE'))},
    );
    expect(find.text('Zimmet detayını aç'), findsNothing);
  });

  testWidgets('T16 "Zimmetle" cihaz seçili açılır; dönünce cihaz detayı, yaşam '
      'döngüsü ve liste kendiliğinden yenilenmiştir (FR-24)', (tester) async {
    final app = await openAt(
      tester,
      'IT_STAFF',
      '/assets',
      responses: {_detail: ok(_asset('AVAILABLE'))},
    );
    await tap(tester, find.text('Dell Latitude 5440'));
    await tap(tester, find.text('Zimmetle'));
    expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
    await tap(tester, find.text('Çalışan *'));
    await tap(tester, find.widgetWithText(ListTile, 'Deneme Kişi'));
    app.responses['/v1/assignments'] = () async =>
        jsonResponse(assignmentJson(), 201);
    app.responses[_detail] = ok(_asset('ASSIGNED'));
    final before = [
      for (final path in [_detail, '$_detail/timeline', '/v1/assets'])
        (path, app.requestCount(path)),
    ];
    await tap(tester, find.widgetWithText(FilledButton, 'Zimmetle'));
    expect(title('Zimmet #7'), findsOneWidget);
    for (final (path, count) in before) {
      expect(app.requestCount(path), count + 1, reason: path);
    }
    await tap(tester, find.byTooltip('Geri'));
    expect(title('A-0001'), findsOneWidget);
    expect(inBar('İade al'), findsOneWidget);
  });

  testWidgets('T16 "İade al": başarıda ve kayıt önceden kapanmışsa cihaz '
      'yenilenir (FR-26)', (tester) async {
    for (final answer in [
      ok(
        assignmentJson(id: 15, assetStatus: 'AVAILABLE', returnType: 'RETURN'),
      ),
      failure(409, 'Bu zimmet zaten iade edilmiş veya bulunamadı'),
    ]) {
      final app = await openAt(
        tester,
        'ADMIN',
        '/assets/1',
        responses: {
          _assignment: ok(assignmentJson(id: 15)),
          '$_assignment/return': answer,
        },
      );
      await tap(tester, find.text('İade al'));
      expect(title('Cihaz iadesi'), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'İyi'));
      app.responses[_detail] = ok(_asset('AVAILABLE'));
      await tap(tester, find.widgetWithText(FilledButton, 'İade al'));
      if (find.text('Kapat').evaluate().isNotEmpty) {
        await tap(tester, find.text('Kapat'));
      }
      expect(title('A-0001'), findsOneWidget);
      expect(inBar('Zimmetle'), findsOneWidget);
      expect(app.requestCount(_detail), 2);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
