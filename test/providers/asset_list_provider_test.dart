import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/page_result.dart';
import 'package:itops_mobile/providers/asset_list_provider.dart';

import '../fakes/fake_asset_repository.dart';

void main() {
  late FakeAssetRepository repo;
  late AssetListProvider list;

  setUp(() {
    repo = FakeAssetRepository();
    list = AssetListProvider(
      repository: repo,
      categoryRepo: FakeCategoryRepository(),
      role: UserRole.admin,
    );
  });

  List<int> ids() => [for (final item in list.items) item.id];

  test('T05 sonraki sayfa eklenir, tekrar gelen cihaz bir kez görünür, son '
      'sayfadan sonra istek gitmez (FR-13)', () async {
    repo.onFetchAssets = (r) async => r.page == 0
        ? FakeAssetRepository.page([1, 2], totalPages: 2, total: 3)
        : FakeAssetRepository.page([2, 3], page: 1, totalPages: 2, total: 3);
    await list.load();
    expect(ids(), [1, 2]);
    expect(list.hasMore, isTrue);

    await list.loadMore();
    expect(ids(), [1, 2, 3]);
    expect(list.hasMore, isFalse);

    await list.loadMore();
    expect(repo.pageRequests, hasLength(2));
  });

  test('T05 sonraki sayfa beklenirken ikinci istek gitmez (FR-13)', () async {
    final second = Completer<PageResult<AssetListItem>>();
    repo.onFetchAssets = (r) async => r.page == 0
        ? FakeAssetRepository.page([1], totalPages: 2)
        : await second.future;
    await list.load();
    final loading = list.loadMore();
    await list.loadMore();
    expect(repo.pageRequests, hasLength(2));
    second.complete(FakeAssetRepository.page([2], page: 1, totalPages: 2));
    await loading;
    expect(ids(), [1, 2]);
  });

  test('T05 sonraki sayfa hatasında liste kalır, yalnızca istenince yeniden '
      'denenir (NFR-01)', () async {
    var fails = true;
    repo.onFetchAssets = (r) async {
      if (r.page == 0) return FakeAssetRepository.page([1], totalPages: 2);
      if (fails) throw const AppException.network();
      return FakeAssetRepository.page([2], page: 1, totalPages: 2);
    };
    await list.load();
    await list.loadMore();
    expect(list.status, ViewStatus.data);
    expect(ids(), [1]);
    expect(list.loadMoreError!.type, AppErrorType.network);

    fails = false;
    await list.loadMore();
    expect(repo.pageRequests, hasLength(2));
    await list.loadMore(retry: true);
    expect(ids(), [1, 2]);
    expect(list.loadMoreError, isNull);
  });

  test('T05 filtre değişince ilk sayfaya dönülür (FR-15)', () async {
    repo.onFetchAssets = (r) async =>
        FakeAssetRepository.page([r.page + 1], page: r.page, totalPages: 3);
    await list.load();
    await list.loadMore();
    list.setStatusFilter(AssetStatus.faulty);
    await pumpEventQueue();
    expect(repo.pageRequests.last.page, 0);
    expect(repo.pageRequests.last.status, AssetStatus.faulty);
    expect(ids(), [1]);
    expect(list.isFiltered, isTrue);

    list.clearFilters();
    await pumpEventQueue();
    expect(repo.pageRequests.last.status, isNull);
    expect(list.isFiltered, isFalse);
  });

  test('T05 geç gelen eski cevap yeni sonucun üstüne yazmaz (FR-15)', () async {
    final slow = Completer<PageResult<AssetListItem>>();
    repo.onFetchAssets = (r) async =>
        r.status == null ? await slow.future : FakeAssetRepository.page([9]);
    final first = list.load();
    list.setStatusFilter(AssetStatus.faulty);
    await pumpEventQueue();
    expect(ids(), [9]);

    slow.complete(FakeAssetRepository.page([1, 2]));
    await first;
    expect(ids(), [9]);
    expect(list.status, ViewStatus.data);
  });

  test(
    'T05 eski sayfa isteği filtre değişiminden sonra eklenmez (FR-15)',
    () async {
      final slow = Completer<PageResult<AssetListItem>>();
      repo.onFetchAssets = (r) async => r.page == 1 && r.status == null
          ? await slow.future
          : FakeAssetRepository.page([r.page + 1], page: r.page, totalPages: 2);
      await list.load();
      final more = list.loadMore();
      list.setStatusFilter(AssetStatus.faulty);
      await pumpEventQueue();
      slow.complete(FakeAssetRepository.page([7], page: 1, totalPages: 2));
      await more;
      expect(ids(), [1]);
      // Yeni listenin sonraki sayfası yüklenebilir.
      await list.loadMore();
      expect(ids(), [1, 2]);
    },
  );

  testWidgets('T05 yazma durunca tek arama isteği gider (FR-15)', (
    tester,
  ) async {
    await list.load();
    list.setQuery('d');
    await tester.pump(const Duration(milliseconds: 200));
    list.setQuery('de');
    list.setQuery('dell ');
    await tester.pump(const Duration(milliseconds: 399));
    expect(repo.pageRequests, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(repo.pageRequests, hasLength(2));
    expect(repo.pageRequests.last.query, 'dell');
  });

  test('T05 yenileme hatasında eski liste kalır (NFR-02)', () async {
    await list.load();
    repo.onFetchAssets = (_) async => throw const AppException.network();
    final error = await list.refresh();
    expect(error!.type, AppErrorType.network);
    expect(ids(), [1]);
    expect(list.status, ViewStatus.data);
  });

  test('T05 cihaz değişince liste kendini yeniler, kapanınca dinlemez '
      '(FR-17, FR-18)', () async {
    await list.load();
    repo.onFetchAssets = (_) async => FakeAssetRepository.page([1, 2]);
    repo.changes.value++;
    await pumpEventQueue();
    expect(ids(), [1, 2]);

    final sent = repo.pageRequests.length;
    list.dispose();
    repo.changes.value++;
    await pumpEventQueue();
    expect(repo.pageRequests, hasLength(sent));
  });

  test('T05 ekran kapandıktan sonra gelen cevap hata vermez', () async {
    final slow = Completer<PageResult<AssetListItem>>();
    repo.onFetchAssets = (_) => slow.future;
    final loading = list.load();
    list.dispose();
    slow.complete(FakeAssetRepository.page([1]));
    await loading;
  });
}
