import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/page_result.dart';
import 'package:itops_mobile/providers/asset_list_provider.dart';
import 'package:itops_mobile/services/list_cache.dart';

import '../fakes/fake_asset_repository.dart';
import '../fakes/memory_list_storage.dart';

const _network = AppException.network();

void main() {
  late FakeAssetRepository repo;
  late MemoryListStorage storage;
  late ListCache cache;
  late DateTime now;
  late ValueNotifier<bool> connected;

  setUp(() {
    repo = FakeAssetRepository();
    storage = MemoryListStorage();
    now = DateTime(2026, 12, 25, 14, 30);
    connected = ValueNotifier(true);
    cache = ListCache(storage, now: () => now, isConnected: connected)
      ..open(userId: 12, role: UserRole.admin);
  });

  AssetListProvider open({AssetStatus? status}) => AssetListProvider(
    repository: repo,
    categoryRepo: FakeCategoryRepository(),
    role: UserRole.admin,
    status: status,
    cache: cache,
  );

  List<int> ids(AssetListProvider list) => [
    for (final item in list.items) item.id,
  ];

  /// Listeyi bir kez başarıyla açar; kopyası telefonda kalır.
  Future<void> seen(List<int> ids, {int? total}) async {
    repo.onFetchAssets = (_) async =>
        FakeAssetRepository.page(ids, total: total);
    await open().load();
    await pumpEventQueue(); // kopya arkada yazılır
  }

  void fail(AppException error) =>
      repo.onFetchAssets = (_) async => throw error;

  test('T08 ağ hatasında son görülen liste alındığı zamanla gösterilir '
      '(FR-63)', () async {
    await seen([1, 2], total: 45);
    now = DateTime(2026, 12, 26, 9);
    fail(_network);
    final list = open();
    await list.load();
    expect(list.status, ViewStatus.data);
    expect(ids(list), [1, 2]);
    expect(list.total, 45);
    expect(list.isOffline, isTrue);
    expect(list.updatedAt!.toLocal(), DateTime(2026, 12, 25, 14, 30));
    expect(list.hasMore, isFalse);
  });

  for (final error in [
    const AppException(AppErrorType.sessionExpired, 'x', statusCode: 401),
    const AppException(AppErrorType.forbidden, 'x', statusCode: 403),
    const AppException.server(statusCode: 500),
  ]) {
    test('T08 ${error.statusCode}: kopya gösterilmez (FR-63)', () async {
      await seen([1]);
      fail(error);
      final list = open();
      await list.load();
      expect(list.status, ViewStatus.error);
      expect(list.isOffline, isFalse);
    });

    test('T08 ${error.statusCode}: çevrimdışı gösterilen liste de kalkar '
        '(FR-63)', () async {
      await seen([1]);
      fail(_network);
      final list = open();
      await list.load();
      fail(error);
      await list.refresh();
      expect(list.status, ViewStatus.error);
      expect(list.isOffline, isFalse);
    });
  }

  test('T08 403 gelince kopya silinir, sonra internet kesilse de görünmez '
      '(FR-63)', () async {
    await seen([1]);
    fail(const AppException(AppErrorType.forbidden, 'x', statusCode: 403));
    await open().load();
    fail(_network);
    final list = open();
    await list.load();
    expect(list.status, ViewStatus.error);
    expect(storage.data, isEmpty);
  });

  test('T08 kopya yoksa bugünkü hata durumu (FR-63, NFR-01)', () async {
    fail(_network);
    final list = open();
    await list.load();
    expect(list.status, ViewStatus.error);
    expect(list.error!.type, AppErrorType.network);
  });

  test('T07 filtreli liste saklanmaz, filtre varken kopya kullanılmaz '
      '(FR-63)', () async {
    await seen([1]);
    final before = Map.of(storage.data);
    repo.onFetchAssets = (_) async => FakeAssetRepository.page([9]);
    final list = open(status: AssetStatus.faulty);
    await list.load();
    expect(storage.data, before);

    fail(_network);
    await list.load();
    expect(list.status, ViewStatus.error);
    list.clearFilters();
    await pumpEventQueue();
    expect(ids(list), [1], reason: 'filtre kalkınca kopya gelir');
  });

  test('T07 sonraki sayfalar kopyaya girmez (FR-63)', () async {
    repo.onFetchAssets = (r) async => r.page == 0
        ? FakeAssetRepository.page([1], totalPages: 2, total: 2)
        : FakeAssetRepository.page([2], page: 1, totalPages: 2, total: 2);
    final list = open();
    await list.load();
    await list.loadMore();
    fail(_network);
    final reopened = open();
    await reopened.load();
    expect(ids(reopened), [1]);
  });

  test('T08 yenileme sırasında internet kesilirse ekrandaki satırlar kalır, '
      'zaman onların zamanıdır (FR-63)', () async {
    await seen([1]);
    final list = open();
    await list.load();
    now = DateTime(2026, 12, 25, 18);
    fail(_network);
    expect((await list.refresh())!.type, AppErrorType.network);
    expect(ids(list), [1]);
    expect(list.isOffline, isTrue);
    expect(list.updatedAt, DateTime(2026, 12, 25, 14, 30));

    repo.onFetchAssets = (_) async => FakeAssetRepository.page([1, 2]);
    expect(await list.refresh(), isNull);
    expect(ids(list), [1, 2]);
    expect(list.isOffline, isFalse);
    expect(list.updatedAt, now);
  });

  test('T08 yükleme sürerken yenilenen liste internetsiz kalınca takılmaz '
      '(FR-63)', () async {
    await seen([1]);
    final first = Completer<PageResult<AssetListItem>>();
    repo.onFetchAssets = (_) => first.future;
    final list = open();
    final loading = list.load();
    fail(_network);
    await list.refresh();
    first.completeError(_network);
    await loading;
    expect(list.status, ViewStatus.data);
    expect(list.isOffline, isTrue);
  });

  group('başka isteğin sonucu (FR-63)', () {
    test('sunucuya ulaşılamayınca açık liste çevrimdışı olur, ek istek '
        'gitmez', () async {
      final list = open();
      await list.load();
      connected.value = false;
      expect(list.isOffline, isTrue);
      expect(ids(list), [1]);
      expect(repo.pageRequests, hasLength(1));
    });

    test('yeniden ulaşılınca liste kendini yeniler', () async {
      final list = open();
      await list.load();
      connected.value = false;
      repo.onFetchAssets = (_) async => FakeAssetRepository.page([2, 1]);
      connected.value = true;
      await pumpEventQueue();
      expect(ids(list), [2, 1]);
      expect(list.isOffline, isFalse);
    });

    test('aşağı kaydıran kullanıcının yeri korunur', () async {
      repo.onFetchAssets = (r) async => FakeAssetRepository.page(
        [r.page + 1],
        page: r.page,
        totalPages: 3,
        total: 3,
      );
      final list = open();
      await list.load();
      await list.loadMore();
      connected.value = false;
      connected.value = true;
      await pumpEventQueue();
      expect(ids(list), [1, 2]);
      expect(list.isOffline, isFalse);
      await list.loadMore();
      expect(ids(list), [1, 2, 3]);
    });

    test('liste kapanınca dinlemez', () async {
      final list = open();
      await list.load();
      list.dispose();
      connected.value = false;
      connected.value = true;
      await pumpEventQueue();
      expect(repo.pageRequests, hasLength(1));
    });
  });
}
