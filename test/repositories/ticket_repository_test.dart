import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/ticket.dart';
import 'package:itops_mobile/repositories/ticket_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_tickets.dart';

void main() {
  late FakeHttpAdapter adapter;
  late int notified;

  TicketRepository repo(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    notified = 0;
    return TicketRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: adapter,
      ),
    )..changes.addListener(() => notified++);
  }

  void expectSent(String method, String path, [Object? data]) {
    final request = adapter.requests.single;
    expect((request.method, request.uri.path), (method, '/api/v1/$path'));
    expect(request.data, data);
  }

  test('T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider '
      '(FR-28, FR-29)', () async {
    final page = pageJson([ticketItemJson()], total: 25, totalPages: 2);
    final result = await repo(page).fetchTickets(query: '  ');
    expect((result.totalElements, result.hasNext), (25, true));
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '0',
      'size': '20',
    });

    await repo(page).fetchTickets(
      page: 1,
      query: ' #12 ',
      open: true,
      status: TicketStatus.waiting,
      priority: TicketPriority.critical,
      mine: true,
      unassigned: true,
    );
    expect(adapter.requests.single.uri.queryParameters, {
      'page': '1',
      'size': '20',
      'q': '#12',
      'open': 'true',
      'status': 'WAITING',
      'priority': 'CRITICAL',
      'mine': 'true',
      'unassigned': 'true',
    });
  });

  test(
    'T02 talep açma: öncelik yalnızca verilirse gövdededir (FR-30)',
    () async {
      const input = TicketInput(
        title: '  Yazıcı ',
        description: '  ',
        type: TicketType.request,
        category: TicketCategory.other,
      );
      await repo(ticketDetailJson(), 201).createTicket(input);
      expectSent('POST', 'tickets', {
        'title': 'Yazıcı',
        'description': null,
        'ticketType': 'REQUEST',
        'category': 'OTHER',
        'assetId': null,
      });
      expect(notified, 1);

      const full = TicketInput(
        title: 'A',
        description: ' B ',
        type: TicketType.incident,
        category: TicketCategory.hardware,
        priority: TicketPriority.high,
        assetId: 5,
      );
      expect(full.toJson(), {
        'title': 'A',
        'description': 'B',
        'ticketType': 'INCIDENT',
        'category': 'HARDWARE',
        'priority': 'HIGH',
        'assetId': 5,
      });
    },
  );

  test('T02 sınıflandırma yalnızca değişen alanı gönderir (FR-34)', () async {
    await repo(ticketDetailJson()).classify(12, priority: TicketPriority.high);
    expectSent('PATCH', 'tickets/12', {'priority': 'HIGH'});
    await repo(
      ticketDetailJson(),
    ).classify(12, category: TicketCategory.software, type: TicketType.request);
    expectSent('PATCH', 'tickets/12', {
      'category': 'SOFTWARE',
      'ticketType': 'REQUEST',
    });
  });

  test('T02 atama; kaldırmada null açıkça gider (FR-35)', () async {
    await repo(ticketDetailJson()).assign(12, 31);
    expectSent('PATCH', 'tickets/12/assign', {'assigneeId': 31});
    await repo(ticketDetailJson()).assign(12, null);
    expectSent('PATCH', 'tickets/12/assign', {'assigneeId': null});
    expect(notified, 1);
  });

  test('T02 durum ve not (FR-36)', () async {
    await repo(ticketDetailJson()).changeStatus(12, TicketStatus.inProgress);
    expectSent('PATCH', 'tickets/12/status', {'status': 'IN_PROGRESS'});
    await repo(ticketDetailJson())
        .changeStatus(12, TicketStatus.resolved, note: ' Kablo değişti ');
    expectSent('PATCH', 'tickets/12/status', {
      'status': 'RESOLVED',
      'note': 'Kablo değişti',
    });
  });

  test('T02 detay ve iş yükü (FR-31, FR-35)', () async {
    expect((await repo(ticketDetailJson()).fetchTicket(12)).ticket.id, 12);
    expectSent('GET', 'tickets/12');
    final staff = await repo(workloadJson()).fetchWorkload();
    expectSent('GET', 'tickets/workload');
    expect(
      [
        for (final s in staff)
          (s.employeeId, s.name, s.activeTickets, s.urgentTickets),
      ],
      [(31, 'Emre Aksoy', 1, 0), (32, 'Deniz Kurt', 4, 2)],
    );
  });

  test('T02 yorum yazma ve silme listeyi yenilemez (FR-32, FR-33)', () async {
    await repo(ticketDetailJson(), 201).addComment(12, ' Tamam ');
    expectSent('POST', 'tickets/12/comments', {'body': 'Tamam'});
    await repo(null, 204).deleteComment(12, 3);
    expectSent('DELETE', 'tickets/12/comments/3');
    expect(notified, 0);
  });

  test('T02 okunamayan cevap server hatası olur, liste yine yenilenir '
      '(NFR-04)', () async {
    final repository = repo({'x': 1});
    await expectLater(
      repository.assign(12, 31),
      throwsA(
        isA<AppException>().having((e) => e.type, 'type', AppErrorType.server),
      ),
    );
    expect(notified, 1);
  });
}
