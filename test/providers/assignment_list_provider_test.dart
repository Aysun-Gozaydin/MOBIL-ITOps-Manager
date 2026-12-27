import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/assignment_filters.dart';
import 'package:itops_mobile/providers/assignment_list_provider.dart';
import 'package:itops_mobile/repositories/assignment_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_user.dart';

/// T04: zimmet listesi ve filtreleri (FR-22, FR-23).
void main() {
  late Future<ResponseBody> Function(RequestOptions request) answer;
  late List<RequestOptions> sent;
  late AssignmentRepository repository;

  AssignmentListProvider provider(String role, [String? filter]) {
    sent = [];
    repository = AssignmentRepository(
      ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
        tokenStorage: InMemoryTokenStorage('t'),
        httpClientAdapter: FakeHttpAdapter((options) {
          sent.add(options);
          return answer(options);
        }),
      ),
    );
    return AssignmentListProvider(
      repository: repository,
      user: sampleUser(role: role),
      initialFilter: filter,
    );
  }

  List<int> ids(AssignmentListProvider list) => [
    for (final a in list.items) a.id,
  ];

  final mine = [
    assignmentJson(id: 4),
    assignmentJson(id: 3, acknowledged: true),
    assignmentJson(id: 2, acknowledged: true, returnType: 'RETURN'),
    assignmentJson(id: 1, returnType: 'TRANSFER'),
  ];

  test('T04 yönetim: "Aktif" ile açılır, filtreler birlikte gider, sonraki '
      'sayfa filtreyi korur (FR-22)', () async {
    answer = (request) async {
      final page = request.queryParameters['page'] as int;
      return jsonResponse(
        pageJson(
          [assignmentJson(id: 10 - page)],
          page: page,
          totalPages: 2,
          total: 2,
        ),
        200,
      );
    };
    final list = provider('IT_STAFF');
    await list.load();
    expect(sent.single.path, '/v1/assignments');
    expect(sent.single.queryParameters, {
      'page': 0,
      'size': 20,
      'active': true,
    });

    list
      ..setState(AssignmentStateFilter.past)
      ..setMine(true);
    await pumpEventQueue();
    // Örnek kullanıcının çalışan numarası 34'tür; kullanıcı numarası (12) gönderilmez.
    const query = {'size': 20, 'active': false, 'employeeId': 34};
    expect(sent.last.queryParameters, {'page': 0, ...query});
    await list.loadMore();
    expect(sent.last.queryParameters, {'page': 1, ...query});
    expect(ids(list), [10, 9]);
    expect((list.total, list.hasMore), (2, false));

    list.applyFilters(const AssignmentFilters());
    await pumpEventQueue();
    expect(sent.last.queryParameters, {'page': 0, 'size': 20});
    expect(list.isFiltered, isFalse);
  });

  test('T04 "Zimmetlerim": filtre telefonda süzülür, yeni istek gitmez '
      '(FR-23)', () async {
    answer = (_) async => jsonResponse(mine, 200);
    final list = provider('EMPLOYEE');
    await list.load();
    expect(ids(list), [4, 3, 2, 1]);
    expect(list.total, 4);
    for (final (filter, expected) in [
      (AssignmentStateFilter.pending, [4]),
      (AssignmentStateFilter.active, [4, 3]),
      (AssignmentStateFilter.past, [2, 1]),
      (null, [4, 3, 2, 1]),
    ]) {
      list.setState(filter);
      await pumpEventQueue();
      expect(ids(list), expected, reason: '$filter');
      expect(list.total, expected.length);
    }
    expect(sent.map((r) => r.path), ['/v1/assignments/my']);

    // Aşağı çekince ve kayıt değişince yeniden istenir.
    await list.refresh();
    expect(sent, hasLength(2));
    await repository.acknowledge(4).then((_) {}, onError: (_) {});
    await pumpEventQueue();
    expect(sent.last.path, '/v1/assignments/my');
  });

  test('T04 "Zimmetlerim": hatadan sonra filtre değişirse yeniden istenir '
      '(NFR-01)', () async {
    answer = (_) async => jsonResponse({'status': 500}, 500);
    final list = provider('EMPLOYEE');
    await list.load();
    expect(list.status, ViewStatus.error);
    answer = (_) async => jsonResponse(mine, 200);
    list.setState(AssignmentStateFilter.pending);
    await pumpEventQueue();
    expect(ids(list), [4]);
    expect(sent, hasLength(2));
  });

  test('T05 adresteki filtre: role uymayan değer varsayılana döner '
      '(FR-12)', () {
    AssignmentStateFilter? state(bool showsAll, String? name) =>
        AssignmentFilters.initial(showsAll: showsAll, name: name).state;
    expect(state(false, 'pending'), AssignmentStateFilter.pending);
    expect(state(false, null), isNull);
    expect(state(false, 'x'), isNull);
    expect(state(true, null), AssignmentStateFilter.active);
    expect(state(true, 'past'), AssignmentStateFilter.past);
    expect(state(true, 'all'), isNull);
    // Backend'de onay bekleyen filtresi yoktur.
    expect(state(true, 'pending'), AssignmentStateFilter.active);
  });
}
