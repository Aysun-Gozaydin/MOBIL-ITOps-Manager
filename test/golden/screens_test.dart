@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_tickets.dart';
import '../fakes/sample_user.dart';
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
      jsonResponse({...assetDetailJson(), 'status': 'AVAILABLE'}, 200);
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

Future<void> Function(WidgetTester) _go(String location) => (tester) async {
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);
  await tester.pumpAndSettle();
};

/// G2 - G8 (docs/modules/design-system.md "Golden testleri").
void main() {
  setUpAll(loadAppFonts);

  goldenApp('giris', harness: AppHarness.new);
  goldenApp('tanitim', harness: () => AppHarness(introSeen: false));
  goldenApp('ana-sayfa', harness: _admin);
  goldenApp('cihaz-listesi', harness: _admin, open: _go('/assets'));
  goldenApp('cihaz-detayi', harness: _admin, open: _go('/assets/1'));
  goldenApp('talep-listesi', harness: _staff, open: _go('/tickets'));
  goldenApp('talep-detayi', harness: _staff, open: _go('/tickets/12'));
}
