@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../accessibility/checked_screens.dart' show goOffline;
import '../fakes/fake_http_adapter.dart';
import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_catalog.dart';
import '../fakes/sample_maintenance.dart';
import '../fakes/sample_notifications.dart';
import '../fakes/sample_tickets.dart';
import '../fakes/sample_user.dart';
import '../screens/search/search_test_helpers.dart';
import 'golden_support.dart';

/// Her cihaz türünden ve durumdan birer satır.
List<Map<String, dynamic>> _rows() => [
  for (final (i, (brand, model, type, category, status, holder)) in const [
    ('Lenovo', 'ThinkPad T14 Gen 5', 'COMPUTER', 'Dizüstü', 'AVAILABLE', null),
    ('Cisco', 'Catalyst 9200', 'NETWORK', 'Ağ Cihazı', 'IN_MAINTENANCE', null),
    ('Dell', 'U2723QE', 'MONITOR', 'Monitör', 'ASSIGNED', 'Işıl İnce'),
    ('HP', 'LaserJet M404', 'PRINTER', 'Yazıcı', 'FAULTY', null),
    ('Logitech', 'MeetUp', 'NONE', 'Aksesuar', 'RETIRED', null),
  ].indexed)
    {
      ...assetListItemJson(id: i + 1, tag: 'A-000${i + 1}', status: status),
      'brand': brand,
      'model': model,
      'specType': type,
      'categoryName': category,
      'holderName': holder,
    },
];

AppHarness _admin() {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: 'ADMIN');
  app.responses['/v1/assets'] = () async =>
      jsonResponse(pageJson(_rows(), total: 5), 200);
  app.responses['/v1/assets/1'] = () async =>
      jsonResponse(assetDetailJson(), 200);
  return app;
}

/// Her kategori ve durumdan birer talep; detayda iki yorum ve bir durum değişikliği.
AppHarness _staff() {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
  final rows = [
    for (final (id, title, category, priority, status, age) in const [
      (12, 'Laptop ekranı titriyor', 'HARDWARE', 'CRITICAL', 'OPEN', 5),
      (
        18,
        'Ortak yazıcı kâğıt sıkıştırıyor',
        'HARDWARE',
        'HIGH',
        'IN_PROGRESS',
        30,
      ),
      (21, 'Toplantı odasında ağ kopuyor', 'NETWORK', 'MEDIUM', 'WAITING', 80),
      (9, 'Ofis lisansı yenilensin', 'SOFTWARE', 'LOW', 'RESOLVED', 6),
      (4, 'Yeni klavye', 'OTHER', 'LOW', 'CLOSED', 50),
    ])
      ticketItemJson(
        id: id,
        title: title,
        category: category,
        priority: priority,
        status: status,
        ageHours: age,
      ),
  ];
  app.responses['/v1/tickets'] = () async =>
      jsonResponse(pageJson(rows, total: 5), 200);
  app.responses['/v1/tickets/12'] = () async => jsonResponse(
    ticketDetailJson(
      ticket: ticketItemJson(
        status: 'IN_PROGRESS',
        priority: 'CRITICAL',
        assigneeId: 32,
        assigneeName: 'Deniz Kurt',
      ),
      comments: [
        commentJson(),
        commentJson(
          id: 2,
          authorId: 34,
          author: 'Deneme Kişi',
          role: 'IT_STAFF',
          body: 'Öğleden sonra bakacağım.',
        ),
      ],
      history: [
        historyJson(null, 'OPEN'),
        historyJson('OPEN', 'IN_PROGRESS', by: 'Deniz Kurt'),
      ],
    ),
    200,
  );
  return app;
}

/// Dört zimmet durumundan birer satır; detayda kullanıcının onay bekleyen zimmeti ve cihazın geçmişi.
AppHarness _assignments() {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
  final rows = [
    for (final (id, brand, model, person, acknowledged, type) in const [
      (7, 'Lenovo', 'ThinkPad T14 Gen 5', 'Deneme Kişi', false, null),
      (6, 'Dell', 'U2723QE', 'Işıl İnce', true, null),
      (5, 'HP', 'LaserJet M404', 'Mert Şahin', true, 'RETURN'),
      (4, 'Logitech', 'MeetUp', 'Ayşe Çelik', false, 'TRANSFER'),
    ])
      {
        ...assignmentJson(
          id: id,
          assetTag: 'A-000$id',
          employeeName: person,
          acknowledged: acknowledged,
          returnType: type,
        ),
        'brand': brand,
        'model': model,
      },
  ];
  app.responses['/v1/assignments'] = () async =>
      jsonResponse(pageJson(rows, total: 4), 200);
  app.responses['/v1/assignments/7'] = () async => jsonResponse(rows[0], 200);
  app.responses['/v1/assets/1/assignments'] = () async => jsonResponse([
    rows[0],
    assignmentJson(
      id: 3,
      employeeName: 'Ayşe Çelik',
      acknowledged: true,
      returnType: 'RETURN',
    ),
  ], 200);
  return app;
}

/// Yedi türden birer bildirim; üçü okunmamış.
AppHarness _notifications() {
  final app = AppHarness(token: 't');
  app.now = DateTime(2026, 12, 27, 14);
  app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
  app.responses['/v1/notifications'] = () async =>
      jsonResponse(pageJson(allNotificationTypes(), total: 7), 200);
  app.responses['/v1/notifications/unread-count'] = () async =>
      jsonResponse({'unread': 3}, 200);
  return app;
}

/// Geciken plan ve dört durum; detayda maliyeti girilmiş, süren bakım.
AppHarness _maintenance() {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
  final rows = [
    for (final (id, model, tag, type, status, date, person) in const [
      (
        4,
        'Dell U2723QE',
        'MN-0009',
        'PREVENTIVE',
        'PLANNED',
        '2026-12-13',
        null,
      ),
      (
        5,
        'HP LaserJet M404',
        'PR-0003',
        'CORRECTIVE',
        'IN_PROGRESS',
        '2026-12-22',
        'Deniz Kurt',
      ),
      (
        6,
        'Cisco Catalyst 9200',
        'NW-0002',
        'CORRECTIVE',
        'WAITING',
        '2026-12-24',
        'Emre Aksoy',
      ),
      (
        7,
        'Lenovo ThinkPad T14 Gen 5',
        'PC-0053',
        'PREVENTIVE',
        'PLANNED',
        '2027-01-09',
        'Deniz Kurt',
      ),
      (
        8,
        'Logitech MeetUp',
        'AK-0011',
        'PREVENTIVE',
        'COMPLETED',
        '2026-12-08',
        'Emre Aksoy',
      ),
    ])
      {
        ...maintenanceJson(
          id: id,
          assetTag: tag,
          type: type,
          status: status,
          scheduledDate: date,
          assigneeName: person,
          overdue: id == 4,
        ),
        'assetModel': model,
      },
  ];
  app.responses['/v1/maintenance'] = () async =>
      jsonResponse(pageJson(rows, total: 5), 200);
  app.responses['/v1/maintenance/5'] = () async => jsonResponse(
    maintenanceDetailJson(
      {
        ...rows[1],
        'startedDate': '2026-12-23',
        'description': 'Kâğıt besleme silindiri aşınmış.',
        'partsReplaced': 'Besleme silindiri',
        'cost': 1850.5,
        'ticketId': 18,
      },
      [
        maintenanceEventJson('PLANNED', changedAt: '2026-12-20T08:00:00Z'),
        maintenanceEventJson(
          'IN_PROGRESS',
          id: 2,
          oldStatus: 'PLANNED',
          changedAt: '2026-12-23T06:30:00Z',
        ),
      ],
    ),
    200,
  );
  return app;
}

/// Dört durumdan birer kişi; 22 onay bekliyor, 21 aktif, 12 oturumdaki yönetici.
AppHarness _users() {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: 'ADMIN');
  for (final user in accountsJson()) {
    app.responses['/v1/users/${user['userId']}'] = () async =>
        jsonResponse(user, 200);
    app.responses['/v1/employees/${user['employeeId']}'] = () async =>
        jsonResponse(employeeJson(id: user['employeeId'] as int), 200);
  }
  return app;
}

/// Beş türden kategoriler; biri boş. İki aktif, bir pasif departman; "Muhasebe"nin iki çalışanı var.
AppHarness _catalog() => _admin()
  ..responses['/v1/asset-categories'] = (() async =>
      jsonResponse(categoriesJson(), 200))
  ..responses['/v1/departments'] = (() async =>
      jsonResponse(departmentsJson(), 200))
  ..responses['/v1/employees'] = (() async =>
      jsonResponse([employeeJson(), employeeJson(id: 35)], 200));

Future<void> Function(WidgetTester) _go(String location) => (tester) async {
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);
  await tester.pumpAndSettle();
};

/// G2 - G18 (docs/modules/design-system.md "Golden testleri").
void main() {
  setUpAll(loadAppFonts);

  goldenApp('giris', harness: AppHarness.new);
  goldenApp('tanitim', harness: () => AppHarness(introSeen: false));
  goldenApp('ana-sayfa', harness: _admin);
  goldenApp('cihaz-listesi', harness: _admin, open: _go('/assets'));
  late AppHarness offline;
  goldenApp(
    'cihaz-listesi-cevrimdisi',
    harness: () =>
        offline = _admin()
          ..responses['/v1/assets'] = () async =>
              jsonResponse(pageJson(_rows(), total: 245), 200),
    open: (tester) async {
      await _go('/assets')(tester);
      await goOffline(tester, offline);
    },
  );
  goldenApp('cihaz-detayi', harness: _admin, open: _go('/assets/1'));
  goldenApp('talep-listesi', harness: _staff, open: _go('/tickets'));
  goldenApp('talep-detayi', harness: _staff, open: _go('/tickets/12'));
  goldenApp(
    'zimmet-listesi',
    harness: _assignments,
    open: _go('/assignments?filter=all'),
  );
  goldenApp(
    'zimmet-detayi',
    harness: _assignments,
    open: _go('/assignments/7'),
  );
  goldenApp('profil', harness: _staff, open: _go('/profile'));
  goldenApp('ayarlar', harness: _staff, open: _go('/settings'));
  goldenApp(
    'bildirim-listesi',
    harness: _notifications,
    open: _go('/notifications'),
  );
  goldenApp(
    'bakim-listesi',
    harness: _maintenance,
    open: _go('/maintenance?filter=all'),
  );
  goldenApp(
    'bakim-listesi-sonu',
    harness: _maintenance,
    devices: const {'telefon'},
    open: (tester) async {
      // Üç düğmeli gezinme çubuğu: 48 dp.
      const navigationBar = FakeViewPadding(bottom: 96);
      tester.view.padding = navigationBar;
      tester.view.viewPadding = navigationBar;
      await _go('/maintenance?filter=all')(tester);
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
    },
  );
  goldenApp('bakim-detayi', harness: _maintenance, open: _go('/maintenance/5'));
  goldenApp(
    'bakim-formu',
    harness: _maintenance,
    open: _go('/maintenance/5/edit'),
  );
  goldenApp('kullanici-listesi', harness: _users, open: _go('/users'));
  goldenApp('kullanici-detayi', harness: _users, open: _go('/users/22'));
  goldenApp(
    'kullanici-detayi-aktif',
    harness: _users,
    devices: const {'telefon'},
    open: _go('/users/21'),
  );
  goldenApp(
    'kullanici-detayi-kendi',
    harness: _users,
    devices: const {'telefon'},
    open: _go('/users/12'),
  );
  for (final (name, route) in const [
    ('kategori-listesi', '/categories'),
    ('kategori-formu', '/categories/1/edit'),
    ('departman-listesi', '/departments'),
    ('departman-formu', '/departments/3/edit'),
  ]) {
    goldenApp(
      name,
      harness: _catalog,
      devices: const {'telefon'},
      open: _go(route),
    );
  }
  goldenApp('denetim-listesi', harness: _admin, open: _go('/audit-logs'));
  goldenApp(
    'denetim-ayrintisi',
    harness: _admin,
    devices: const {'telefon'},
    open: (tester) async {
      await _go('/audit-logs')(tester);
      await tester.tap(find.textContaining('Kategori #5'));
      await tester.pumpAndSettle();
    },
  );
  goldenApp(
    'arama-sonuclari',
    harness: () => _admin()..responses.addAll(searchResponses()),
    open: (tester) async {
      await _go('/search')(tester);
      await search(tester, 'monitör');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    },
  );
  goldenApp(
    'rapor-cihazlar',
    harness: _staff,
    devices: const {'telefon'},
    open: _go('/reports'),
  );
  goldenApp(
    'rapor-talepler',
    harness: _staff,
    devices: const {'telefon'},
    open: (tester) async {
      await _go('/reports')(tester);
      await tester.tap(find.widgetWithText(Tab, 'Talepler'));
      await tester.pumpAndSettle();
    },
  );
  goldenApp(
    'rapor-bakim',
    harness: _staff,
    devices: const {'telefon'},
    open: (tester) async {
      await _go('/reports')(tester);
      await tester.tap(find.widgetWithText(Tab, 'Bakım'));
      await tester.pumpAndSettle();
    },
  );
  goldenApp(
    'rapor-maliyet',
    harness: _admin,
    open: (tester) async {
      await _go('/reports')(tester);
      await tester.tap(find.widgetWithText(Tab, 'Maliyet'));
      await tester.pumpAndSettle();
    },
  );
}
