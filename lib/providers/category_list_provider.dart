import '../models/asset_category.dart';
import '../repositories/category_repository.dart';
import 'paged_list_provider.dart';

/// Kategori listesinin durumu (FR-55). Uç sayfasızdır; az kayıt olduğu için arama yoktur.
class CategoryListProvider extends PagedListProvider<AssetCategory> {
  CategoryListProvider(this._repo) : super(changes: _repo.changes);

  final CategoryRepository _repo;

  @override
  bool get isFiltered => false;

  @override
  int idOf(AssetCategory item) => item.id;

  @override
  Future<ListSlice<AssetCategory>> fetchSlice(Object? cursor) async {
    final items = await _repo.fetchAll();
    return (items: items, total: items.length, next: null);
  }
}
