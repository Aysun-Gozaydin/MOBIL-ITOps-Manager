import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/action_bar.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/info_row.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _one = '/v1/users/21';
const _employee = '/v1/employees/51';
const _status = '/v1/users/21/status';
const _role = '/v1/users/21/role';

const _approve = 'Onayla';
const _reject = 'Reddet';
const _changeRole = 'Rolü değiştir';
const _disable = 'Hesabı kapat';
const _enable = 'Hesabı aç';

void main() {
  Future<AppHarness> open(
    WidgetTester tester,
    Map<String, dynamic> user, {
    String role = 'ADMIN',
    bool isEmployeeActive = true,
    Responses responses = const {},
    Size size = const Size(400, 900),
    double textScale = 1,
  }) => openAt(
    tester,
    role,
    '/users/21',
    size: size,
    textScale: textScale,
    responses: {
      _one: ok(user),
      _employee: ok(employeeJson(id: 51, active: isEmployeeActive)),
      ...responses,
    },
  );

  Map<String, String> rows(WidgetTester tester) => {
    for (final row in tester.widgetList<InfoRow>(find.byType(InfoRow)))
      row.label: row.value,
  };

  Set<String> buttons(WidgetTester tester) => {
    for (final label in [_approve, _reject, _changeRole, _disable, _enable])
      if (find.text(label).evaluate().isNotEmpty) label,
  };

  testWidgets('T06 bölümler (FR-48)', (tester) async {
    await open(tester, accountJson());
    expect(title('Kullanıcı'), findsOneWidget);
    expect(find.text('Elif Şahin'), findsOneWidget);
    final shown = rows(tester);
    expect(shown.remove('Son giriş'), startsWith('25.12.2026'));
    expect(shown, {
      'Rol': 'Çalışan',
      'Durum': 'Aktif',
      'Kayıt': '01.12.2026',
      'Onay': '02.12.2026',
      'E-posta': 'kisi21@ornek.local',
      'Telefon': '0532 000 00 21',
      'Birim': 'Muhasebe',
    });
    expect(buttons(tester), {_changeRole, _disable});
  });

  testWidgets('T06 boş alanlar ve geçici parola; çalışan kaydı gelmese de '
      'sayfa açılır (FR-48, FR-52)', (tester) async {
    await open(
      tester,
      accountJson(
        status: 'PENDING',
        approved: false,
        lastLoginAt: null,
        mustChangePassword: true,
      )..['phone'] = null,
      responses: {_employee: networkError},
    );
    expect(rows(tester), {
      'Rol': 'Çalışan',
      'Durum': 'Onay bekliyor',
      'Kayıt': '01.12.2026',
      'Son giriş': 'Henüz giriş yapmadı',
      'E-posta': 'kisi21@ornek.local',
      'Telefon': 'Eklenmemiş',
      'Birim': 'Alınamadı',
    });
    expect(find.text('Geçici parolasını henüz değiştirmedi'), findsOneWidget);
    expect(buttons(tester), {_approve, _reject});
  });

  testWidgets('T06 BT personeli işlem çubuğunu görmez (FR-48, R14)', (
    tester,
  ) async {
    await open(
      tester,
      accountJson(status: 'PENDING', approved: false),
      role: 'IT_STAFF',
    );
    expect(find.text('Elif Şahin'), findsOneWidget);
    expect(find.byType(ActionBar), findsNothing);
  });

  testWidgets('T06 kendi hesabında düğme yok, nedeni yazar (FR-50, FR-51)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/users/12',
      responses: {'/v1/users/12': ok(userJson(role: 'ADMIN'))},
    );
    expect(
      find.text('Kendi rolünüzü ve hesabınızı değiştiremezsiniz'),
      findsOneWidget,
    );
    expect(buttons(tester), isEmpty);
  });

  testWidgets('T06 çalışanı pasif kapalı hesapta nedeni yazar (FR-51)', (
    tester,
  ) async {
    await open(
      tester,
      accountJson(status: 'DISABLED'),
      isEmployeeActive: false,
    );
    expect(find.text('Çalışan kaydı pasif'), findsOneWidget);
    expect(
      find.text('Çalışan kaydı pasif olduğu için hesap açılamaz'),
      findsOneWidget,
    );
    expect(buttons(tester), isEmpty);
  });

  // (işlem, başlangıç, giden durum, sonuç, pencerenin başlığı, mesaj)
  final changes = [
    (
      _approve,
      accountJson(status: 'PENDING', approved: false),
      'ACTIVE',
      accountJson(),
      'Başvuru onaylansın mı?',
      'Başvuru onaylandı',
    ),
    (
      _reject,
      accountJson(status: 'PENDING', approved: false),
      'DISABLED',
      accountJson(status: 'DISABLED', approved: false),
      'Başvuru reddedilsin mi?',
      'Başvuru reddedildi',
    ),
    (
      _disable,
      accountJson(),
      'DISABLED',
      accountJson(status: 'DISABLED'),
      'Hesap kapatılsın mı?',
      'Hesap kapatıldı',
    ),
    (
      _enable,
      accountJson(status: 'DISABLED'),
      'ACTIVE',
      accountJson(),
      'Hesap açılsın mı?',
      'Hesap açıldı',
    ),
  ];
  for (final (label, before, sent, after, question, done) in changes) {
    testWidgets('T07 $label: "Vazgeç" istek göndermez, onay $sent gönderir '
        '(FR-49, FR-51, NFR-08)', (tester) async {
      final app = await open(tester, before, responses: {_status: ok(after)});
      await tap(tester, find.text(label));
      expect(find.text(question), findsOneWidget);
      expect(find.textContaining('Elif Şahin'), findsWidgets);
      await tap(tester, find.text('Vazgeç'));
      expect(app.requestCount(_status), 0);

      await tap(tester, find.text(label));
      await tap(tester, find.widgetWithText(FilledButton, label).last);
      expect(app.lastTo(_status).data, {'status': sent});
      expect(app.requestCount(_status), 1);
      expect(find.text(done), findsOneWidget);
      expect(rows(tester)['Durum'], isNot(rowsStatusOf(before)));
    });
  }

  testWidgets('T07 onay metni e-postayı, rolü ve geri dönülmediğini söyler '
      '(FR-49)', (tester) async {
    await open(tester, accountJson(status: 'PENDING', approved: false));
    await tap(tester, find.text(_approve));
    expect(
      find.text(
        'Elif Şahin, kisi21@ornek.local adresiyle Çalışan olarak giriş '
        'yapabilecek. Hesap yeniden "Onay bekliyor" durumuna dönmez.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('T07 rol değiştirme: aynı rol istek göndermez, yeni rol onayla '
      'gider (FR-50)', (tester) async {
    final app = await open(
      tester,
      accountJson(),
      responses: {_role: ok(accountJson(role: 'IT_STAFF'))},
    );
    await tap(tester, find.text(_changeRole));
    await tap(tester, find.widgetWithText(ListTile, 'Çalışan'));
    expect(find.byType(AlertDialog), findsNothing);

    await tap(tester, find.text(_changeRole));
    await tap(tester, find.widgetWithText(ListTile, 'BT Personeli'));
    expect(
      find.text(
        'Elif Şahin, Çalışan yerine BT Personeli olsun mu? Yeni yetkiler '
        'hemen geçerli olur.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Değiştir'));
    expect(app.sent.where((r) => r.path == _role).map((r) => r.data), [
      {'role': 'IT_STAFF'},
    ]);
    expect(rows(tester)['Rol'], 'BT Personeli');
    expect(find.text('Rol değiştirildi'), findsOneWidget);
  });

  testWidgets('T07 BT personelinde açık iş, yöneticilikte yetki uyarısı '
      '(FR-50, FR-51)', (tester) async {
    await open(tester, accountJson(role: 'IT_STAFF'));
    const warning = 'kendiliğinden devredilmez';
    await tap(tester, find.text(_disable));
    expect(find.textContaining(warning), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    await tap(tester, find.text(_changeRole));
    await tap(tester, find.widgetWithText(ListTile, 'Yönetici'));
    expect(find.textContaining(warning), findsOneWidget);
    expect(
      find.textContaining('Yönetici bütün hesapları ve kayıtları'),
      findsOneWidget,
    );
  });

  for (final (backend, shown) in const [
    (
      'Sistemdeki son aktif ADMIN pasifleştirilemez veya rolü düşürülemez; '
          'önce başka bir ADMIN atayın',
      'Sistemde en az bir aktif yönetici kalmalı',
    ),
    (
      'Pasif çalışanın hesabı aktifleştirilemez; önce çalışanı aktifleştirin',
      'Pasif çalışanın hesabı aktifleştirilemez; önce çalışanı aktifleştirin',
    ),
    ('Bilinmeyen çakışma', 'Bilinmeyen çakışma'),
  ]) {
    testWidgets('T07 409 pencerede yazar, kayıt yeniden okunur: $shown '
        '(FR-51)', (tester) async {
      final app = await open(
        tester,
        accountJson(),
        responses: {_status: failure(409, backend)},
      );
      await tap(tester, find.text(_disable));
      await tap(tester, find.widgetWithText(FilledButton, _disable).last);
      expect(find.text(shown), findsOneWidget);
      await tap(tester, find.text('Kapat'));
      expect(app.requestCount(_one), 2);
      expect(rows(tester)['Durum'], 'Aktif');
    });
  }

  testWidgets('T07 ağ hatasında mesaj, kayıt yeniden okunur (NFR-04)', (
    tester,
  ) async {
    final app = await open(
      tester,
      accountJson(),
      responses: {_status: networkError},
    );
    await tap(tester, find.text(_disable));
    await tap(tester, find.widgetWithText(FilledButton, _disable).last);
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(app.requestCount(_one), 2);
  });

  testWidgets('T07 rolü bu sırada düşen yönetici 403 alınca ana sayfaya döner '
      '(R13)', (tester) async {
    final app = await open(
      tester,
      accountJson(),
      responses: {_status: failure(403, 'Bu işlem için yetkiniz yok')},
    );
    app.repo.onFetchMe = () async => sampleUser();
    await tap(tester, find.text(_disable));
    await tap(tester, find.widgetWithText(FilledButton, _disable).last);
    expect(title('Ana sayfa'), findsOneWidget);
  });

  testWidgets('T06 olmayan kullanıcıda "Geri dön" (NFR-01)', (tester) async {
    await open(
      tester,
      accountJson(),
      responses: {_one: failure(404, 'Kullanıcı bulunamadı')},
    );
    expect(find.text(AppErrorMessages.notFound), findsOneWidget);
    await tap(tester, find.text('Geri dön'));
    expect(title('Kullanıcılar'), findsOneWidget);
  });

  testWidgets('T07 listeden açılıp onaylanan kişi listede de değişir (FR-49)', (
    tester,
  ) async {
    final pending = accountJson(status: 'PENDING', approved: false);
    final app = await openAt(
      tester,
      'ADMIN',
      '/users',
      responses: {
        '/v1/users': ok([pending]),
        _one: ok(pending),
        _employee: ok(employeeJson(id: 51)),
        _status: ok(accountJson()),
      },
    );
    await tap(tester, find.byType(AppListRow));
    app.responses['/v1/users'] = ok([accountJson()]);
    await tap(tester, find.text(_approve));
    await tap(tester, find.widgetWithText(FilledButton, _approve).last);
    await tap(tester, find.byTooltip('Geri'));
    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('Onay bekliyor'), findsNothing);
  });

  for (final size in checkedSizes) {
    testWidgets('T19 detay ${size.width.toInt()} dp, %130 yazı: taşma yok '
        '(NFR-05)', (tester) async {
      await open(
        tester,
        accountJson(status: 'PENDING', approved: false),
        size: size,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      await tap(tester, find.text(_approve));
      expect(tester.takeException(), isNull);
    });
  }
}

/// İşlemden önceki "Durum" yazısı.
String rowsStatusOf(Map<String, dynamic> user) =>
    switch ((user['accountStatus'], user['approvedAt'])) {
      ('PENDING', _) => 'Onay bekliyor',
      ('ACTIVE', _) => 'Aktif',
      (_, null) => 'Reddedildi',
      _ => 'Kapalı',
    };
