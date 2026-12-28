import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/filter_menu.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_catalog.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _api = '/v1/departments';
const _employees = '/v1/employees';
const _deactivate = 'Pasife al';
const _conflict =
    'Aktif çalışanı olan departman pasife alınamaz; önce çalışanları başka '
    'departmana taşıyın veya pasife alın';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, String label) => tester
    .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
    .enabled;

void main() {
  /// "Muhasebe"nin (3) iki çalışanı var, "Lojistik"in (2) yok, "Arşiv" (1) pasif.
  Future<AppHarness> open(
    WidgetTester tester,
    String location, {
    Responses responses = const {},
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    'ADMIN',
    location,
    size: size,
    textScale: textScale,
    responses: {
      _api: ok(departmentsJson()),
      _employees: ok([employeeJson(), employeeJson(id: 35)]),
      ...responses,
    },
  );

  List<(String, String?)> rows(WidgetTester tester) => [
    for (final row in tester.widgetList<AppListRow>(find.byType(AppListRow)))
      (row.title, row.details),
  ];

  Iterable<Object?> bodies(AppHarness app, String method) =>
      app.sent.where((r) => r.method == method).map((r) => r.data);

  testWidgets('T13 liste: çalışan sayısı, pasif en altta ve etiketli (FR-57, '
      'NFR-10)', (tester) async {
    await open(tester, '/departments');
    expect(rows(tester), [
      ('Lojistik', '0 aktif çalışan'),
      ('Muhasebe', '2 aktif çalışan'),
      ('Arşiv', '0 aktif çalışan'),
    ]);
    final chip = tester.widget<StatusChip>(find.byType(StatusChip));
    expect(chip.label, 'Pasif');
    expect(chip.icon, isNotNull);
  });

  testWidgets('T13 durum süzgeci istek göndermez (FR-57)', (tester) async {
    final app = await open(
      tester,
      '/departments',
      responses: {
        _api: ok([departmentJson()]),
      },
    );
    Future<void> choose(String option) async {
      await tap(tester, find.byType(FilterMenu<bool>));
      await tap(tester, find.widgetWithText(ListTile, option));
    }

    await choose('Pasif');
    expect(find.text('Pasif departman yok'), findsOneWidget);
    await tap(tester, find.text('Filtreleri temizle'));
    expect(rows(tester), hasLength(1));
    await choose('Aktif');
    expect(find.text('1 departman'), findsOneWidget);
    expect(app.requestCount(_api), 1);
  });

  testWidgets('T13 çalışanlar gelmezse liste sayısız açılır (NFR-01)', (
    tester,
  ) async {
    await open(tester, '/departments', responses: {_employees: networkError});
    expect(rows(tester), hasLength(3));
    expect(rows(tester).map((row) => row.$2), everyElement(isNull));
  });

  testWidgets('T13 liste gelmezse hata ve "Tekrar dene" (NFR-01)', (
    tester,
  ) async {
    final app = await open(
      tester,
      '/departments',
      responses: {_api: networkError},
    );
    app.responses[_api] = ok(departmentsJson());
    await tap(tester, find.text('Tekrar dene'));
    expect(rows(tester), hasLength(3));
  });

  testWidgets('T13 ekleme: kurallar ve gövde; yeni kayıtta "Durum" yok '
      '(FR-58, NFR-03)', (tester) async {
    final app = await open(tester, '/departments/new');
    expect(find.text('Durum'), findsNothing);
    final submit = find.widgetWithText(FilledButton, 'Departman ekle');
    await tap(tester, submit);
    expect(find.text('Departman adı zorunludur'), findsOneWidget);
    await _type(tester, 'Ad *', 'muhasebe');
    await _type(tester, 'Açıklama', 'a' * 256);
    await tap(tester, submit);
    expect(find.text('Bu isimde bir departman zaten var'), findsOneWidget);
    expect(find.text('Açıklama en fazla 255 karakter'), findsOneWidget);
    expect(bodies(app, 'POST'), isEmpty);

    await _type(tester, 'Ad *', 'Satış');
    await _type(tester, 'Açıklama', '');
    app.responses[_api] = () async => app.sent.last.method == 'POST'
        ? jsonResponse(departmentJson(id: 9, name: 'Satış'), 201)
        : jsonResponse(departmentsJson(), 200);
    await tap(tester, submit);
    expect(bodies(app, 'POST'), [
      {'name': 'Satış', 'description': null},
    ]);
    expect(title('Departmanlar'), findsOneWidget);
    expect(find.text('Departman eklendi'), findsOneWidget);
  });

  testWidgets('T13 güncelleme iki alanı da gönderir (FR-58)', (tester) async {
    final app = await open(
      tester,
      '/departments/3/edit',
      responses: {'$_api/3': ok(departmentJson())},
    );
    expect(
      find.text('Departman değişiklikleri denetim kaydına yazılmaz.'),
      findsOneWidget,
    );
    await _type(tester, 'Ad *', 'Finans');
    await tap(tester, find.text('Kaydet'));
    expect(bodies(app, 'PUT'), [
      {'name': 'Finans', 'description': 'Fatura ve ödemeler'},
    ]);
    expect(find.text('Kaydedildi'), findsOneWidget);
  });

  testWidgets('T13 çalışanı olan departmanda düğme kapalı, nedeni yazar '
      '(FR-59, AC-18)', (tester) async {
    await open(tester, '/departments/3/edit');
    expect(find.text('2 aktif çalışanı var; pasife alınamaz'), findsOneWidget);
    expect(_isEnabled(tester, _deactivate), isFalse);
  });

  testWidgets('T13 pasife alma sorar, yeniden açma sormaz; yazılan ad kalır '
      '(FR-59, NFR-08)', (tester) async {
    const path = '$_api/2/status';
    final app = await open(tester, '/departments/2/edit');
    await _type(tester, 'Ad *', 'Depo');
    app.responses[path] = ok(departmentJson(id: 2, active: false));
    await tap(tester, find.text(_deactivate));
    expect(find.text('Departman pasife alınsın mı?'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(bodies(app, 'PATCH'), isEmpty);

    await tap(tester, find.text(_deactivate));
    await tap(tester, find.widgetWithText(FilledButton, _deactivate));
    expect(find.text('Departman pasife alındı'), findsOneWidget);

    app.responses[path] = ok(departmentJson(id: 2));
    await tap(tester, find.text('Yeniden aç'));
    expect(find.text('Departman yeniden açıldı'), findsOneWidget);
    expect(bodies(app, 'PATCH'), [
      {'active': false},
      {'active': true},
    ]);
    expect(find.text('Depo'), findsOneWidget);
    expect(_isEnabled(tester, _deactivate), isTrue);
  });

  testWidgets('T13 sayı alınamazsa düğme açık; 409 mesajı yazar, sayı yeniden '
      'okunur (FR-59, AC-18)', (tester) async {
    final app = await open(
      tester,
      '/departments/3/edit',
      responses: {
        _employees: networkError,
        '$_api/3/status': failure(409, _conflict),
      },
    );
    expect(_isEnabled(tester, _deactivate), isTrue);
    await tap(tester, find.text(_deactivate));
    app.responses[_employees] = ok([employeeJson()]);
    await tap(tester, find.widgetWithText(FilledButton, _deactivate));
    expect(find.text(_conflict), findsOneWidget);
    await tap(tester, find.text('Kapat'));
    expect(find.text('1 aktif çalışanı var; pasife alınamaz'), findsOneWidget);
    expect(_isEnabled(tester, _deactivate), isFalse);
  });

  testWidgets('T13 olmayan departman (NFR-01)', (tester) async {
    await open(tester, '/departments/99/edit');
    expect(find.text('Departman bulunamadı'), findsOneWidget);
  });

  for (final size in checkedSizes) {
    for (final location in ['/departments', '/departments/3/edit']) {
      testWidgets('T19 $location ${size.width.toInt()} dp, %130 yazı: taşma '
          'yok (NFR-05)', (tester) async {
        await open(tester, location, size: size, textScale: 1.3);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
