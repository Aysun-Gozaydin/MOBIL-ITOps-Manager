import 'package:flutter/foundation.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/asset_category.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/page_result.dart';
import 'package:itops_mobile/repositories/asset_repository.dart';
import 'package:itops_mobile/repositories/category_repository.dart';

import 'sample_assets.dart';

typedef AssetPageRequest = ({
  int page,
  String query,
  AssetStatus? status,
  int? categoryId,
});

/// Süzgeçteki kategoriler boş gelir.
class FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<AssetCategory>> fetchAll() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Cevapları testin verdiği cihaz repository'si.
class FakeAssetRepository implements AssetRepository {
  @override
  final ValueNotifier<int> changes = ValueNotifier(0);

  Future<PageResult<AssetListItem>> Function(AssetPageRequest request)
  onFetchAssets = (request) async => page([1]);
  Future<List<AssetListItem>> Function() onFetchMyAssets = () async => [];

  final List<AssetPageRequest> pageRequests = [];

  static PageResult<AssetListItem> page(
    List<int> ids, {
    int page = 0,
    int totalPages = 1,
    int? total,
  }) => PageResult(
    content: [
      for (final id in ids)
        AssetListItem.fromJson(assetListItemJson(id: id, tag: 'A-$id')),
    ],
    page: page,
    size: 20,
    totalElements: total ?? ids.length,
    totalPages: totalPages,
  );

  @override
  Future<PageResult<AssetListItem>> fetchAssets({
    int page = 0,
    int size = 20,
    String query = '',
    AssetStatus? status,
    int? categoryId,
  }) {
    final request = (
      page: page,
      query: query,
      status: status,
      categoryId: categoryId,
    );
    pageRequests.add(request);
    return onFetchAssets(request);
  }

  @override
  Future<List<AssetListItem>> fetchMyAssets() => onFetchMyAssets();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
