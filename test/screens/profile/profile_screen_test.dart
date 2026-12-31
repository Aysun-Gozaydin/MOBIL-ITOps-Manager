import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/user.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _route = '/profile';
const _employee = '/v1/employees/34';

final _sheet = find.byType(BottomSheet);
final _phoneField = find.descendant(
  of: _sheet,
  matching: find.byType(TextField),
);

Future<void> _openSheet(WidgetTester tester) async {
  await tap(tester, find.text('Telefonu güncelle'));
  expect(_sheet, findsOneWidget);
}

Future<void> _save(WidgetTester tester, String phone) async {
  await tester.enterText(_phoneField, phone);
  await tester.pump();
  await tap(tester, find.text('Kaydet'));
}

/// Kaydettikten sonra: panel kapandı ve geri gelmedi, Profil hâlâ açık.
Future<void> _expectBackOnProfile(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  expect(_sheet, findsNothing);
  expect(title('Profil'), findsOneWidget);
}

void main() {
  for (final (role, label) in [
    ('ADMIN', 'Yönetici'),
    ('IT_STAFF', 'BT Personeli'),
    ('EMPLOYEE', 'Çalışan'),
  ]) {
    testWidgets('T17 $role kendi bilgilerini görür (FR-53)', (tester) async {
      await openAt(tester, role, _route);
      expect(title('Profil'), findsOneWidget);
      expect(
        tester.widget<GradientHeader>(find.byType(GradientHeader)).subtitle,
        'Uzman · $label',
      );
      for (final text in [
        'Deneme Kişi',
        'deneme@ornek.local',
        '0532 000 00 00',
        'Muhasebe',
        'Uzman',
        '01.12.2026',
        'Bu bilgileri yöneticiniz günceller.',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.textContaining('25.12.2026'), findsOneWidget);
    });
  }

  testWidgets('T17 birim yüklenirken ve alınamazken ekranın kalanı çalışır '
      '(NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'EMPLOYEE',
      _route,
      responses: {_employee: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('0532 000 00 00'), findsOneWidget);
    pending.complete(networkError());
    await tester.pumpAndSettle();
    expect(find.text('Alınamadı'), findsOneWidget);
    expect(find.text('Telefonu güncelle'), findsOneWidget);
    app.responses[_employee] = ok(employeeJson());
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('Muhasebe'), findsOneWidget);
  });

  testWidgets('T17 telefonsuz ve unvansız kullanıcı (FR-53)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/more');
    app.auth.applyUser(
      User.fromJson(
        userJson()
          ..['phone'] = null
          ..['jobTitle'] = null
          ..['lastLoginAt'] = null,
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Deneme Kişi'));
    expect(find.text('Eklenmemiş'), findsOneWidget);
    expect(find.text('Telefon ekle'), findsOneWidget);
    expect(find.text('Unvan'), findsNothing);
    expect(find.text('Son giriş'), findsNothing);
    expect(
      tester.widget<GradientHeader>(find.byType(GradientHeader)).subtitle,
      'Çalışan',
    );
  });

  testWidgets('T17 aşağı çekince kişi ve birim yenilenir; hatada eskiler '
      'kalır (NFR-02)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    app.repo.onFetchMe = () async =>
        User.fromJson(userJson()..['phone'] = '0555 111 11 11');
    app.responses[_employee] = ok(employeeJson(department: 'Satış'));
    await pullDown(tester, find.byType(GradientHeader));
    expect(find.text('0555 111 11 11'), findsOneWidget);
    expect(find.text('Satış'), findsOneWidget);
    expect(title('Profil'), findsOneWidget);

    app.repo.onFetchMe = () async => throw const AppException.network();
    app.responses[_employee] = networkError;
    await pullDown(tester, find.byType(GradientHeader));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(find.text('0555 111 11 11'), findsOneWidget);
    expect(find.text('Satış'), findsOneWidget);
  });

  testWidgets('T18 telefon güncellenir; panel kapanır, geri gelmez; "Diğer" '
      've Profil yeni kişiyi gösterir (FR-53)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/more');
    await tap(tester, find.text('Deneme Kişi'));
    await _openSheet(tester);
    expect(
      tester.widget<TextField>(_phoneField).controller!.text,
      '0532 000 00 00',
    );
    expect(
      tester.widget<TextField>(_phoneField).keyboardType,
      TextInputType.phone,
    );
    await _save(tester, ' 0555 000 00 00 ');
    expect(find.text('Telefon güncellendi'), findsOneWidget);
    expect(app.repo.phones, ['0555 000 00 00']);
    await _expectBackOnProfile(tester);
    expect(find.text('0555 000 00 00'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(title('Diğer'), findsOneWidget);
    expect(_sheet, findsNothing);
  });

  testWidgets('T18 boşaltınca uyarır ve siler (FR-53)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    await _openSheet(tester);
    expect(find.text('Telefon numaranız silinecek.'), findsNothing);
    await tester.enterText(_phoneField, '  ');
    await tester.pump();
    expect(find.text('Telefon numaranız silinecek.'), findsOneWidget);
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Telefon silindi'), findsOneWidget);
    expect(app.repo.phones, ['']);
    await _expectBackOnProfile(tester);
    expect(find.text('Eklenmemiş'), findsOneWidget);
  });

  testWidgets('T18 değişmeyen ve geçersiz değerde istek gitmez '
      '(FR-53, NFR-03)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    await _openSheet(tester);
    await _save(tester, '0555 abc');
    expect(find.text('Geçerli bir telefon numarası girin'), findsOneWidget);
    expect(_sheet, findsOneWidget);
    await _save(tester, '0532 000 00 00 ');
    expect(_sheet, findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(app.repo.phones, isEmpty);
  });

  testWidgets('T18 sunucu hatası alanın altında, ağ hatası panelde; yazılan '
      'korunur (FR-53, NFR-03)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    app.repo.onUpdatePhone = (_) async => throw const AppException(
      AppErrorType.validation,
      'Geçersiz istek',
      fieldErrors: {'phone': 'Sunucunun telefon hatası'},
    );
    await _openSheet(tester);
    await _save(tester, '0555 000 00 00');
    expect(
      tester.widget<TextField>(_phoneField).decoration!.errorText,
      'Sunucunun telefon hatası',
    );
    expect(find.text('Geçersiz istek'), findsNothing);

    app.repo.onUpdatePhone = (_) async => throw const AppException.network();
    await _save(tester, '0555 000 00 01');
    expect(
      find.descendant(
        of: _sheet,
        matching: find.text(AppErrorMessages.network),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(_phoneField).controller!.text,
      '0555 000 00 01',
    );
    app.repo.onUpdatePhone = null;
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Telefon güncellendi'), findsOneWidget);
  });

  testWidgets('T18 kaydederken panel kapanmaz, ikinci istek gitmez '
      '(FR-53)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    final answer = Completer<User>();
    app.repo.onUpdatePhone = (_) => answer.future;
    await _openSheet(tester);
    await tester.enterText(_phoneField, '0555 000 00 00');
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(_sheet, findsOneWidget);
    expect(app.repo.phones, hasLength(1));
    answer.complete(User.fromJson(userJson()..['phone'] = '0555 000 00 00'));
    await tester.pumpAndSettle();
    await _expectBackOnProfile(tester);
  });

  testWidgets('T20 "Diğer"de parola ve çıkış yok; parola Profil\'den açılır: '
      'hatalı parola, sonra başarı (FR-05)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/more');
    expect(find.text('Parolamı değiştir'), findsNothing);
    expect(find.text('Çıkış yap'), findsNothing);
    await tap(tester, find.text('Deneme Kişi'));
    await tap(tester, find.text('Parolamı değiştir'));
    app.repo.onChangePassword = () async => throw const AppException(
      AppErrorType.validation,
      'Mevcut parola hatalı',
    );
    final fields = find.byType(TextFormField);
    for (final (index, text) in [
      'uydurma-1',
      'uydurma-22',
      'uydurma-22',
    ].indexed) {
      await tester.enterText(fields.at(index), text);
    }
    await tap(tester, find.text('Parolayı değiştir'));
    expect(find.text('Mevcut parola hatalı'), findsOneWidget);
    app.repo.onChangePassword = () async => 'yenilenen-token';
    await tap(tester, find.text('Parolayı değiştir'));
    expect(find.text('Parolanız değiştirildi'), findsOneWidget);
    expect(title('Profil'), findsOneWidget);
  });

  for (final size in checkedSizes) {
    testWidgets('T22 Profil ${size.width.toInt()}×${size.height.toInt()} dp, '
        '%130 yazı, klavye açık panel: taşma yok (NFR-05)', (tester) async {
      await openAt(tester, 'ADMIN', _route, size: size, textScale: 1.3);
      await tester.ensureVisible(find.text('Parolamı değiştir'));
      await tester.pumpAndSettle();
      await _openSheet(tester);
      tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.45);
      await tester.enterText(_phoneField, '');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('Kaydet')).dy,
        lessThanOrEqualTo(size.height * 0.55),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
