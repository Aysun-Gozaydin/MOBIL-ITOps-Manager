import 'dart:async';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/department.dart';
import '../repositories/asset_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/department_repository.dart';
import 'form_submit_provider.dart';

/// Cihaz formunun durumu: seçim listelerini yükler, formu gönderir (FR-17, FR-18).
class AssetFormProvider extends FormSubmitProvider {
  AssetFormProvider({
    required this._assets,
    required this._categoryRepo,
    required this._departments,
    this.assetId,
  });

  final AssetRepository _assets;
  final CategoryRepository _categoryRepo;
  final DepartmentRepository _departments;

  /// Düzenlenen cihaz; eklemede null.
  final int? assetId;

  bool _closed = false;
  ViewStatus _loadStatus = ViewStatus.loading;
  AppException? _loadError;
  AssetDetail? _asset;
  AssetDetail? _saved;
  List<AssetCategory> _categories = const [];
  List<Department> _activeDepartments = const [];

  /// Form açılmadan önceki yüklemenin durumu; kategori yoksa `empty`.
  ViewStatus get loadStatus => _loadStatus;
  AppException? get loadError => _loadError;
  AssetDetail? get asset => _asset;

  /// Başarılı gönderimden sonra sunucunun döndürdüğü kayıt.
  AssetDetail? get saved => _saved;
  List<AssetCategory> get categories => _categories;
  List<Department> get departments => _activeDepartments;

  Future<void> load() async {
    _loadStatus = ViewStatus.loading;
    _loadError = null;
    if (!_closed) notifyListeners();
    try {
      final id = assetId;
      final (categories, departments, asset) = await (
        _categoryRepo.fetchAll(),
        _departments.fetchActive(),
        id == null ? Future<AssetDetail?>.value() : _assets.fetchAsset(id),
      ).wait;
      _categories = categories;
      _asset = asset;
      _activeDepartments = _withCurrent(departments, asset);
      _loadStatus = categories.isEmpty ? ViewStatus.empty : ViewStatus.data;
    } on ParallelWaitError<
      Object?,
      (AsyncError?, AsyncError?, AsyncError?)
    > catch (e) {
      final cause = (e.errors.$3 ?? e.errors.$1 ?? e.errors.$2)?.error;
      _loadError = cause is AppException ? cause : const AppException.server();
      _loadStatus = ViewStatus.error;
    }
    if (!_closed) notifyListeners();
  }

  Future<bool> save(AssetInput input, {required int categoryId}) =>
      submit(() async {
        final id = assetId;
        _saved = id == null
            ? await _assets.createAsset(categoryId, input)
            : await _assets.updateAsset(id, input);
      });

  /// Cihazın mevcut departmanı pasifse o da seçim listesinde kalır (iş kuralı 5).
  static List<Department> _withCurrent(
    List<Department> active,
    AssetDetail? asset,
  ) {
    final id = asset?.departmentId;
    if (id == null || active.any((d) => d.id == id)) return active;
    return [
      ...active,
      Department(id: id, name: asset!.departmentName ?? '', active: false),
    ];
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
