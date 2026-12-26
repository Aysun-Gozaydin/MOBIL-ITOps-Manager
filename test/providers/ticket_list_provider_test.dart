import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/ticket_filters.dart';
import 'package:itops_mobile/providers/ticket_list_provider.dart';
import 'package:itops_mobile/repositories/ticket_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_tickets.dart';

/// T04: talep listesi ve "Acil" filtresi (FR-28, FR-29, iş kuralı 9).
void main() {
  late Future<ResponseBody> Function(Map<String, dynamic> query) answer;
  late List<Map<String, dynamic>> sent;

  TicketListProvider provider([TicketFilters filters = const TicketFilters()]) {
    sent = [];
    return TicketListProvider(
      repository: TicketRepository(
        ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
          tokenStorage: InMemoryTokenStorage('t'),
          httpClientAdapter: FakeHttpAdapter((options) {
            sent.add(options.queryParameters);
            return answer(options.queryParameters);
          }),
        ),
      ),
      filters: filters,
    );
  }

  ResponseBody page(
    List<int> ids,
    String priority, {
    int page = 0,
    int pages = 1,
    int? total,
  }) => jsonResponse(
    pageJson(
      [for (final id in ids) ticketItemJson(id: id, priority: priority)],
      page: page,
      totalPages: pages,
      total: total ?? ids.length,
    ),
    200,
  );

  List<int> ids(TicketListProvider list) => [for (final t in list.items) t.id];
  const urgent = TicketFilters(
    status: TicketStatusFilter.unresolved,
    priority: TicketPriorityFilter.urgent,
  );

  test('önce kritikler, bitince yüksekler; toplam ikisinin toplamı', () async {
    answer = (q) async => switch ((q['priority'], q['page'])) {
      ('CRITICAL', 0) => page([1, 2], 'CRITICAL', pages: 2, total: 3),
      ('CRITICAL', 1) => page([3], 'CRITICAL', page: 1, pages: 2, total: 3),
      ('HIGH', 0) => page([4, 5], 'HIGH', pages: 2, total: 4),
      ('HIGH', 1) => page([5, 6, 7], 'HIGH', page: 1, pages: 2, total: 4),
      _ => throw StateError('$q'),
    };
    final list = provider(urgent);
    await list.load();
    expect(
      [ids(list), list.total, list.hasMore],
      [
        [1, 2],
        7,
        true,
      ],
    );
    expect(sent.every((q) => q['open'] == true), isTrue);

    await list.loadMore();
    expect(
      [ids(list), list.total, list.hasMore],
      [
        [1, 2, 3],
        7,
        true,
      ],
    );
    await list.loadMore();
    expect(
      [ids(list), list.total],
      [
        [1, 2, 3, 4, 5],
        7,
      ],
    );
    await list.loadMore();
    // Tekrar gelen 5 bir kez görünür.
    expect(
      [ids(list), list.total],
      [
        [1, 2, 3, 4, 5, 6, 7],
        7,
      ],
    );
    expect(list.hasMore, isFalse);
  });

  test('ikisi de tek sayfaysa hepsi birlikte gelir', () async {
    answer = (q) async => q['priority'] == 'CRITICAL'
        ? page([1, 2], 'CRITICAL')
        : page([3], 'HIGH');
    final list = provider(urgent);
    await list.load();
    expect(
      [ids(list), list.total, list.hasMore],
      [
        [1, 2, 3],
        3,
        false,
      ],
    );
  });

  test('kritik yoksa yükseklerden başlar, ikisi de yoksa boştur', () async {
    var high = [9];
    answer = (q) async =>
        q['priority'] == 'CRITICAL' ? page([], 'CRITICAL') : page(high, 'HIGH');
    final list = provider(urgent);
    await list.load();
    expect(ids(list), [9]);
    high = [];
    await list.load();
    expect((list.status, list.total), (ViewStatus.empty, 0));
  });

  test('ikinci liste gelmezse eksik sayı gösterilmez, hata olur', () async {
    answer = (q) async => q['priority'] == 'CRITICAL'
        ? page([1], 'CRITICAL')
        : jsonResponse({'status': 500}, 500);
    final list = provider(urgent);
    await list.load();
    expect(
      (list.status, list.error!.type),
      (ViewStatus.error, AppErrorType.server),
    );
  });

  test('tek öncelikte ve filtresizde tek istek gider', () async {
    answer = (_) async => page([1], 'LOW');
    final list = provider();
    await list.load();
    expect(sent, [
      {'page': 0, 'size': 20},
    ]);
    list.setPriority(TicketPriorityFilter.low);
    await pumpEventQueue();
    expect(sent.last, {'page': 0, 'size': 20, 'priority': 'LOW'});
    expect(sent, hasLength(2));
  });

  test('filtreler isteğe doğru çevrilir', () async {
    answer = (_) async => page([1], 'LOW');
    final list = provider(
      const TicketFilters(
        query: 'ağ',
        status: TicketStatusFilter.waiting,
        assignment: TicketAssignmentFilter.mine,
      ),
    );
    await list.load();
    expect(sent.single, {
      'page': 0,
      'size': 20,
      'q': 'ağ',
      'status': 'WAITING',
      'mine': true,
    });
    list.applyFilters(
      const TicketFilters(
        status: TicketStatusFilter.unresolved,
        assignment: TicketAssignmentFilter.unassigned,
      ),
    );
    await pumpEventQueue();
    expect(sent.last, {
      'page': 0,
      'size': 20,
      'open': true,
      'unassigned': true,
    });
  });

  test('geç gelen eski cevap yeni filtrenin sonucunu bozmaz', () async {
    final slow = Completer<ResponseBody>();
    answer = (q) =>
        q.containsKey('status') ? Future.value(page([2], 'LOW')) : slow.future;
    final list = provider();
    final first = list.load();
    list.setStatus(TicketStatusFilter.closed);
    await pumpEventQueue();
    slow.complete(page([1], 'LOW'));
    await first;
    expect(ids(list), [2]);
  });
}
