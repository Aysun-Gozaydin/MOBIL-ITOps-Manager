import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/paged_list_view.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_catalog.dart';
import '../fakes/sample_maintenance.dart';
import '../fakes/sample_tickets.dart';
import '../fakes/sample_user.dart';

/// Yüzen düğme listenin son satırını örtmez (NFR-05). Alt menüsüz açılan listelerde (zimmet, bakım)
/// düğme telefonun gezinme çubuğunun üstüne çıkar; pay bu boşluğa eklenir.
void main() {
  final lists = <String, (String, String, Map<String, dynamic> Function(int))>{
    'cihaz': ('/assets', '/v1/assets', (i) => assetListItemJson(id: i)),
    'talep': ('/tickets', '/v1/tickets', (i) => ticketItemJson(id: i)),
    'zimmet': (
      '/assignments?filter=all',
      '/v1/assignments',
      (i) => assignmentJson(id: i),
    ),
    'kullanıcı': (
      '/users',
      '/v1/users',
      (i) => accountJson(id: i, firstName: 'Kişi $i'),
    ),
    'kategori': (
      '/categories',
      '/v1/asset-categories',
      (i) => categoryJson(id: i, name: 'Kategori $i'),
    ),
    'departman': (
      '/departments',
      '/v1/departments',
      (i) => departmentJson(id: i, name: 'Departman $i'),
    ),
    'bakım': (
      '/maintenance?filter=all',
      '/v1/maintenance',
      (i) => maintenanceJson(id: i),
    ),
  };

  const unpaged = {'/v1/users', '/v1/asset-categories', '/v1/departments'};

  for (final MapEntry(key: name, value: (route, api, row)) in lists.entries) {
    for (final (navigation, inset) in const [
      ('hareketle', 24.0),
      ('üç düğmeli', 48.0),
    ]) {
      testWidgets(
        '$name listesi, $navigation gezinme: sona kaydırınca son satır '
        'yüzen düğmenin üstünde kalır (NFR-05)',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(360, 800);
          tester.view.padding = FakeViewPadding(bottom: inset);
          tester.view.viewPadding = FakeViewPadding(bottom: inset);
          addTearDown(tester.view.reset);
          final app = AppHarness(token: 't');
          app.repo.onFetchMe = () async => sampleUser(role: 'ADMIN');
          final rows = [for (var i = 1; i <= 12; i++) row(i)];
          app.responses[api] = () async => jsonResponse(
            // Yönetim uçları sayfasızdır.
            unpaged.contains(api) ? rows : pageJson(rows, total: 12),
            200,
          );
          await app.pump(tester);
          GoRouter.of(tester.element(find.byType(Scaffold).last)).go(route);
          await tester.pumpAndSettle();

          final scroll = tester
              .widget<CustomScrollView>(
                find.descendant(
                  of: find.byWidgetPredicate((w) => w is PagedListView),
                  matching: find.byType(CustomScrollView),
                ),
              )
              .controller!;
          while (scroll.offset < scroll.position.maxScrollExtent) {
            scroll.jumpTo(scroll.position.maxScrollExtent);
            await tester.pumpAndSettle();
          }

          final lastRow = tester.getRect(find.byType(AppListRow).last);
          final fab = tester.getRect(find.byType(ModuleFab));
          expect(fab.top - lastRow.bottom, inInclusiveRange(8, 24));
        },
      );
    }
  }
}
