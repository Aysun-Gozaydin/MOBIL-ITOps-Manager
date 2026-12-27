import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_tickets.dart';
import 'assets/asset_test_helpers.dart';

/// Üç sayfalı listenin ortak sözü: aşağı çekince yenilenir, sona yaklaşınca devam eder.
void main() {
  final lists = <String, (String, Map<String, dynamic> Function(int))>{
    '/assets': (
      '/v1/assets',
      (id) => assetListItemJson(id: id, tag: 'KAYIT-$id'),
    ),
    '/tickets': (
      '/v1/tickets',
      (id) => ticketItemJson(id: id, title: 'KAYIT-$id'),
    ),
    '/assignments': (
      '/v1/assignments',
      (id) => {...assignmentJson(id: id), 'assetTag': 'KAYIT-$id'},
    ),
  };
  final list = find.byType(Scrollable).first;

  lists.forEach((route, source) {
    final (path, row) = source;

    testWidgets('$route: üç sayfa kendiliğinden gelir, sonda istek durur '
        '(NFR-09)', (tester) async {
      final app = await openAt(tester, 'ADMIN', route);
      Future<ResponseBody> answer() async {
        final page = app.lastTo(path).queryParameters['page'] as int;
        final from = page * 20 + 1;
        final to = page == 2 ? 45 : from + 19;
        return jsonResponse(
          pageJson(
            [for (var id = from; id <= to; id++) row(id)],
            page: page,
            total: 45,
            totalPages: 3,
          ),
          200,
        );
      }

      app.responses[path] = answer;
      await pullDown(tester, find.byType(AppListRow).first);
      app.sent.clear();
      await tester.scrollUntilVisible(
        find.textContaining('KAYIT-45'),
        400,
        scrollable: list,
        maxScrolls: 60,
      );
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(
        [
          for (final r in app.sent)
            if (r.path == path) r.queryParameters['page'],
        ],
        [1, 2],
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('$route: aşağı çekince ilk sayfa yeniden istenir; boş liste de '
        'yenilenir (NFR-02)', (tester) async {
      final app = await openAt(
        tester,
        'ADMIN',
        route,
        responses: {path: ok(pageJson([], total: 0))},
      );
      expect(find.byType(AppListRow), findsNothing);
      for (final id in [71, 72]) {
        app.responses[path] = ok(pageJson([row(id)]));
        final before = app.requestCount(path);
        await tester.flingFrom(
          const Offset(200, 420),
          const Offset(0, 350),
          1000,
        );
        await tester.pumpAndSettle();
        expect(app.requestCount(path), before + 1);
        expect(app.lastTo(path).queryParameters['page'], 0);
        expect(find.textContaining('KAYIT-$id'), findsOneWidget);
      }
    });
  });
}
