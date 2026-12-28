import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/widgets/picker_field.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _users = '/v1/users';
const _employees = '/v1/employees';
const _submit = 'Hesabı aç';
const _password = 'Gecici-Parola-1';

void main() {
  /// 52'nin hesabı var, 90'ın yok. İlk GET listeyi, sonraki POST [created]'ı alır.
  Future<AppHarness> open(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    'ADMIN',
    '/users/new',
    size: size,
    textScale: textScale,
    responses: {
      _employees: ok([
        employeeJson(id: 52, firstName: 'Işıl', lastName: 'Öztürk'),
        employeeJson(id: 90, firstName: 'Zeynep', lastName: 'Ak'),
      ]),
      '/v1/users/21': ok(accountJson(mustChangePassword: true)),
      '/v1/employees/51': ok(employeeJson(id: 51)),
    },
  );

  Future<void> fill(WidgetTester tester) async {
    await tap(tester, find.byType(PickerField));
    await tap(tester, find.text('Zeynep Ak'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'BT Personeli'));
    await tester.enterText(find.byType(TextField), _password);
    await tester.pumpAndSettle();
  }

  testWidgets('T08 zorunlu alanlar ve parola kuralı; istek gitmez (FR-52, '
      'NFR-03)', (tester) async {
    final app = await open(tester);
    await tap(tester, find.text(_submit));
    expect(find.text('Çalışan zorunludur'), findsOneWidget);
    expect(find.text('Rol zorunludur'), findsOneWidget);
    expect(find.text('Parola en az 8 karakter olmalıdır'), findsOneWidget);
    // Alttaki liste GET atar; hesap açma isteği gitmez.
    expect(app.sent.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('T08 panelde yalnızca hesabı olmayan çalışan var (FR-52)', (
    tester,
  ) async {
    final app = await open(tester);
    await tap(tester, find.byType(PickerField));
    expect(find.text('Zeynep Ak'), findsOneWidget);
    expect(find.text('Işıl Öztürk'), findsNothing);
    expect(app.lastTo(_employees).queryParameters, {'active': true});
  });

  testWidgets('T08 aday yoksa panel söyler (FR-52)', (tester) async {
    final app = await open(tester);
    app.responses[_employees] = ok([employeeJson(id: 52)]);
    await tap(tester, find.byType(PickerField));
    expect(find.text('Hesabı olmayan aktif çalışan yok'), findsOneWidget);
  });

  testWidgets('T08 kayıt: gövde, yeni kullanıcının detayı, geri tuşu forma '
      'dönmez (FR-52)', (tester) async {
    final app = await open(tester);
    await fill(tester);
    app.responses[_users] = ok(accountJson(mustChangePassword: true));
    await tap(tester, find.text(_submit));
    final request = app.sent.singleWhere((r) => r.method == 'POST');
    expect(request.path, _users);
    expect(request.data, {
      'employeeId': 90,
      'role': 'IT_STAFF',
      'temporaryPassword': _password,
    });
    expect(title('Kullanıcı'), findsOneWidget);
    expect(find.text('Hesap açıldı'), findsOneWidget);
    expect(find.text(_password), findsNothing);
    app.responses[_users] = ok(accountsJson());
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Hesap aç'), findsNothing);
  });

  testWidgets('T08 409: mesaj, çalışan yeniden seçilir, parola kalır (FR-52)', (
    tester,
  ) async {
    final app = await open(tester);
    await fill(tester);
    app.responses[_users] = failure(
      409,
      'Bu çalışanın zaten bir kullanıcı hesabı var',
    );
    await tap(tester, find.text(_submit));
    expect(
      find.text('Bu çalışanın zaten bir kullanıcı hesabı var'),
      findsOneWidget,
    );
    await tap(tester, find.text('Kapat'));
    expect(tester.widget<PickerField>(find.byType(PickerField)).value, isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      _password,
    );
  });

  testWidgets('T08 backend parola kuralı formun içinde yazar (NFR-03)', (
    tester,
  ) async {
    final app = await open(tester);
    await fill(tester);
    app.responses[_users] = failure(400, 'Parola çok uzun');
    await tap(tester, find.text(_submit));
    expect(find.text('Parola çok uzun'), findsOneWidget);
    app.responses[_users] = () => jsonResponseWithFields({
      'temporaryPassword': 'Geçici parola zorunludur',
    });
    await tap(tester, find.text(_submit));
    expect(find.text('Geçici parola zorunludur'), findsOneWidget);
  });

  testWidgets('T08 kaydedilmemiş form çıkışta sorar (FR-52)', (tester) async {
    await open(tester);
    await fill(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaybolacak'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(title('Hesap aç'), findsOneWidget);
  });

  for (final size in checkedSizes) {
    testWidgets('T19 form ${size.width.toInt()} dp, %130 yazı: taşma yok '
        '(NFR-05)', (tester) async {
      await open(tester, size: size, textScale: 1.3);
      await tap(tester, find.text(_submit));
      expect(tester.takeException(), isNull);
    });
  }
}
