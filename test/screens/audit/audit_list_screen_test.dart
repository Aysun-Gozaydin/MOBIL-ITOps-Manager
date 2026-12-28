import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/providers/audit_list_provider.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/app_refresh.dart';
import 'package:itops_mobile/widgets/date_field.dart';
import 'package:itops_mobile/widgets/filter_menu.dart';
import 'package:itops_mobile/widgets/info_row.dart';
import 'package:itops_mobile/widgets/section_header.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_audit.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _api = '/v1/audit-logs';
const _missing = 'Departman, çalışan ve parola değişiklikleri burada görünmez.';

void main() {
  Future<AppHarness> open(
    WidgetTester tester, {
    Responses responses = const {},
    Size size = const Size(400, 1200),
    double textScale = 1,
    bool settle = true,
  }) => openAt(
    tester,
    'ADMIN',
    '/audit-logs',
    size: size,
    textScale: textScale,
    responses: responses,
    settle: settle,
  );

  List<(String, String?)> rows(WidgetTester tester) => [
    for (final row in tester.widgetList<AppListRow>(find.byType(AppListRow)))
      (row.title, row.details),
  ];

  List<(String, String)> details(WidgetTester tester) => [
    for (final row in tester.widgetList<InfoRow>(find.byType(InfoRow)))
      (row.label, row.value),
  ];

  AuditListProvider provider(WidgetTester tester) =>
      Provider.of(tester.element(find.byType(AppRefresh)), listen: false);

  Future<void> choose(WidgetTester tester, String menu, String option) async {
    await tap(
      tester,
      find.byWidgetPredicate((w) => w is FilterMenu && w.name == menu),
    );
    await tap(tester, find.widgetWithText(ListTile, option));
  }

  testWidgets('T15 satırlar, gün başlıkları ve eksik işlemler notu (FR-60, '
      'FR-61)', (tester) async {
    await open(tester, responses: {_api: ok(pageJson(auditJson(), total: 4))});
    expect(rows(tester), [
      ('Rol değiştirildi · Kullanıcı #110', 'Ahmet Yılmaz · 09:32'),
      ('Güncellendi · Kategori #5', 'Deniz Kurt · 08:05'),
      ('Giriş başarısız · Kullanıcı', 'Bilinmeyen kullanıcı · 14:32'),
      ('Giriş yapıldı · Kullanıcı #1', 'Ahmet Yılmaz · 18.12.2026 11:00'),
    ]);
    expect(
      [
        for (final header in tester.widgetList<SectionHeader>(
          find.byType(SectionHeader),
        ))
          header.title,
      ],
      ['Bugün', 'Dün', 'Daha eski'],
    );
    expect(find.text('4 kayıt\n$_missing'), findsOneWidget);
  });

  testWidgets('T15 süzgeçler istekte gider; temizlenir ve geri alınır '
      '(FR-60)', (tester) async {
    final app = await open(tester);
    await choose(tester, 'İşlem', 'Rol değiştirildi');
    await choose(tester, 'Kayıt türü', 'Kullanıcı');
    const filtered = {
      'page': 0,
      'size': 20,
      'action': 'ROLE_CHANGE',
      'entityType': 'users',
    };
    expect(app.lastTo(_api).queryParameters, filtered);
    app.responses[_api] = ok(pageJson(const []));
    await choose(tester, 'İşlem', 'Silindi');
    expect(find.text('Bu ölçütlere uyan kayıt yok'), findsOneWidget);
    expect(find.text(_missing), findsOneWidget);
    await tap(tester, find.text('Filtreleri temizle'));
    expect(app.lastTo(_api).queryParameters, {'page': 0, 'size': 20});
    await tap(tester, find.text('Geri al'));
    expect(app.lastTo(_api).queryParameters, {...filtered, 'action': 'DELETE'});
  });

  testWidgets('T15 takvimden seçilen gün gider, temizlenince kalkar (FR-60)', (
    tester,
  ) async {
    final app = await open(tester);
    await tap(tester, find.byType(DateField).first);
    await tap(tester, find.text('15'));
    await tap(tester, find.text('Tamam'));
    expect(
      app.lastTo(_api).queryParameters['from'],
      matches(RegExp(r'^\d{4}-\d{2}-15$')),
    );
    await tap(tester, find.byTooltip('Başlangıç tarihini temizle'));
    expect(app.lastTo(_api).queryParameters, {'page': 0, 'size': 20});
  });

  testWidgets('T15 ters tarih aralığında istek gitmez, nedeni yazar (FR-60, '
      'NFR-03)', (tester) async {
    final app = await open(tester);
    final before = app.requestCount(_api);
    provider(tester).applyFilters((
      action: null,
      entityType: null,
      from: DateTime(2026, 12, 20),
      to: DateTime(2026, 12, 10),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Bitiş tarihi başlangıçtan önce olamaz'), findsOneWidget);
    expect(app.requestCount(_api), before);
    // Yenileme son geçerli süzgeçle gider.
    await pullDown(tester, find.byType(AppListRow).first);
    expect(app.lastTo(_api).queryParameters, {'page': 0, 'size': 20});
  });

  testWidgets('T15 aynı gün geçerli aralıktır (FR-60)', (tester) async {
    final app = await open(tester);
    final day = DateTime(2026, 12, 20);
    provider(tester)
        .applyFilters((action: null, entityType: null, from: day, to: day));
    await tester.pumpAndSettle();
    expect(app.lastTo(_api).queryParameters, {
      'page': 0,
      'size': 20,
      'from': '2026-12-20',
      'to': '2026-12-20',
    });
  });

  testWidgets('T15 sonraki sayfa kaydırınca gelir (NFR-09)', (tester) async {
    final app = await open(tester, size: const Size(400, 700));
    app.responses[_api] = () async {
      final page = app.lastTo(_api).queryParameters['page'] as int;
      return jsonResponse({
        'content': [
          for (var i = 0; i < 20; i++) auditEntryJson(id: 100 - page * 20 - i),
        ],
        'page': page,
        'size': 20,
        'totalElements': 40,
        'totalPages': 2,
      }, 200);
    };
    await pullDown(tester, find.byType(AppListRow).first);
    expect(provider(tester).items, hasLength(20));
    await tester.fling(
      find.byType(AppListRow).first,
      const Offset(0, -3000),
      4000,
    );
    await tester.pumpAndSettle();
    expect(app.lastTo(_api).queryParameters['page'], 1);
    expect(provider(tester).items, hasLength(40));
  });

  testWidgets('T15 ayrıntı: eski → yeni; istek gitmez, yalnızca GET atılır '
      '(FR-61, AC-19)', (tester) async {
    final app = await open(tester);
    final before = app.requests.length;
    await tap(tester, find.byType(AppListRow).first);
    expect(details(tester), [
      ('Kayıt', 'Kullanıcı #110'),
      ('İşlemi yapan', 'Ahmet Yılmaz'),
      ('Zaman', '26.12.2026 09:32'),
      ('Rol', 'Çalışan → BT Personeli'),
    ]);
    expect(app.requests, hasLength(before));
    expect(
      app.sent.where((r) => r.path.startsWith(_api)).map((r) => r.method),
      everyElement('GET'),
    );
  });

  testWidgets('T15 değişmeyen alanlar istenince açılır (FR-61)', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('Güncellendi · Kategori #5'));
    expect(details(tester).skip(3), [('Bakım aralığı (gün)', 'Boş → 365')]);
    await tap(tester, find.text('Değişmeyen 2 alanı göster'));
    expect(details(tester).skip(4), [
      ('Ad', 'Telefon'),
      ('Teknik özellik türü', 'Yok'),
    ]);
  });

  testWidgets('T15 değersiz kayıt ve başarısız giriş (FR-61)', (tester) async {
    await open(tester);
    await tap(tester, find.text('Giriş yapıldı · Kullanıcı #1'));
    expect(find.text('Bu işlemde değer kaydedilmez.'), findsOneWidget);
    await tester.tapAt(const Offset(200, 50));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Giriş başarısız · Kullanıcı'));
    expect(details(tester).skip(3), [
      ('Neden', 'Kayıtlı olmayan e-posta'),
      ('E-posta', 'yok@ornek.local'),
    ]);
  });

  testWidgets('T15 yükleniyor, hata, tekrar dene (NFR-01)', (tester) async {
    final app = await open(
      tester,
      settle: false,
      responses: {
        _api: () =>
            Future.delayed(const Duration(seconds: 2), () => networkError()),
      },
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_api] = ok(pageJson(auditJson()));
    await tap(tester, find.text('Tekrar dene'));
    expect(rows(tester), hasLength(4));
  });

  testWidgets('T15 türler gelmezse yalnızca o süzgeç görünmez (NFR-01)', (
    tester,
  ) async {
    await open(tester, responses: {'$_api/entity-types': networkError});
    expect(find.text('İşlem'), findsOneWidget);
    expect(find.text('Kayıt türü'), findsNothing);
    expect(rows(tester), hasLength(4));
  });

  for (final size in checkedSizes) {
    testWidgets('T19 denetim ${size.width.toInt()} dp, %130 yazı: taşma yok '
        '(NFR-05)', (tester) async {
      await open(tester, size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      await tap(tester, find.byType(AppListRow).first);
      expect(tester.takeException(), isNull);
    });
  }
}
