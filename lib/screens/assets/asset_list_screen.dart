import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/permissions.dart';
import '../../models/asset.dart';
import '../../models/enums.dart';
import '../../providers/asset_list_provider.dart';
import '../../providers/asset_list_request.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/maintenance_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/status_chip.dart';
import 'widgets/asset_filter_bar.dart';
import 'widgets/asset_status_flow.dart';

/// Ekran 5: Cihaz listesi. Yönetici ve BT bütün cihazları, çalışan kendi cihazlarını görür
/// (FR-13, FR-14, FR-15).
class AssetListScreen extends StatelessWidget {
  const AssetListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => AssetListProvider(
        repository: context.read<AssetRepository>(),
        categoryRepo: context.read<CategoryRepository>(),
        role: role,
        relatedChanges: Listenable.merge([
          context.read<AssignmentRepository>().changes,
          context.read<MaintenanceRepository>().changes,
        ]),
        // Ana sayfa kartıyla açıldıysa istenen filtre (FR-12).
        status: context.read<AssetListRequest>().take(),
      )..load(),
      child: _AssetListView(role: role),
    );
  }
}

class _AssetListView extends StatefulWidget {
  const _AssetListView({required this.role});

  final UserRole role;

  String get title => AppSection.assets.label(role);
  bool get canCreate => can(role, AppAction.assetCreate);

  @override
  State<_AssetListView> createState() => _AssetListViewState();
}

class _AssetListViewState extends State<_AssetListView> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _scroll = ScrollController();
  late final AssetListRequest _request;

  @override
  void initState() {
    super.initState();
    _request = context.read<AssetListRequest>()..addListener(_applyRequest);
    _focusSearchIfAsked();
  }

  /// Ana sayfadaki arama çubuğundan gelindiyse yazmaya hazır açılır (FR-72).
  void _focusSearchIfAsked() {
    if (!_request.takeSearchFocus()) return;
    // Kutu bu karede kurulur; sekme görünür olunca odaklanır.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  /// Sekme açık kaldığı için ekran yeniden kurulmaz; yeni kart isteği burada uygulanır.
  void _applyRequest() {
    _search.clear();
    // Önceki liste kaydırılmış olabilir; etkin filtre görünsün diye başa dönülür.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<AssetListProvider>().showOnly(_request.take());
    _focusSearchIfAsked();
  }

  @override
  void dispose() {
    _request.removeListener(_applyRequest);
    _search.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openPage(String path) {
    // Odak aramada kalırsa dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(path);
  }

  void _clearFilters() {
    final list = context.read<AssetListProvider>();
    final previous = list.filters;
    _search.clear();
    list.clearFilters();
    showUndoMessage(
      context,
      'Filtreler temizlendi',
      onUndo: () {
        // Kullanıcı bu sırada çıkış yapmış olabilir.
        if (!mounted) return;
        _search.text = previous.query;
        list.applyFilters(previous);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssetListProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'QR / barkod okut',
            icon: const Icon(AppIcons.qrCodeScanner),
            onPressed: () => _openPage(AppRoutes.assetScan),
          ),
        ],
      ),
      floatingActionButton: widget.canCreate
          ? ModuleFab(
              module: AppModule.assets,
              icon: AppIcons.add,
              label: 'Cihaz ekle',
              onPressed: () => _openPage(AppRoutes.assetNew),
            )
          : null,
      body: PagedListView(
        list: list,
        module: AppModule.assets,
        scrollController: _scroll,
        hasFab: widget.canCreate,
        filterBar: list.showsAll
            ? AssetFilterBar(
                searchController: _search,
                searchFocus: _searchFocus,
              )
            : null,
        // Ana sayfadaki "Toplam cihaz" emeklileri saymaz; fark burada açıklanır.
        totalText: !list.showsAll
            ? null
            : list.statusFilter == null
            ? '${list.total} cihaz (emekliler dahil)'
            : '${list.total} cihaz',
        empty: _emptyInfo(list),
        itemBuilder: (asset) => _AssetTile(
          key: ValueKey(asset.id),
          asset: asset,
          role: widget.role,
        ),
      ),
    );
  }

  EmptyListInfo _emptyInfo(AssetListProvider list) {
    if (!list.showsAll) {
      return const EmptyListInfo(
        icon: AppIcons.devices,
        message: 'Üzerinize zimmetli cihaz yok',
        hint: 'Size bir cihaz zimmetlenince burada görünür.',
      );
    }
    if (!list.isFiltered) {
      return const EmptyListInfo(
        icon: AppIcons.devices,
        message: 'Henüz cihaz yok',
        hint: '"Cihaz ekle" ile ilk cihazı kaydedin.',
      );
    }
    return EmptyListInfo(
      icon: AppIcons.devices,
      illustration: IllustrationKind.noResults,
      message: 'Aramanızla eşleşen kayıt yok',
      hint: 'Aramayı kısaltın veya filtreleri kaldırın.',
      action: FilledButton.tonal(
        onPressed: _clearFilters,
        child: const Text('Filtreleri temizle'),
      ),
    );
  }
}

class _AssetTile extends StatelessWidget {
  const _AssetTile({super.key, required this.asset, required this.role});

  final AssetListItem asset;
  final UserRole role;

  void _open(BuildContext context) {
    // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(
      '${AppSection.assets.route}/${asset.id}',
      extra: asset.specType.name,
    );
  }

  void _changeStatus(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    final list = context.read<AssetListProvider>();
    changeAssetStatus(
      context,
      role: role,
      assetTag: asset.assetTag,
      current: asset.status,
      change: (status) => list.changeStatus(asset.id, status),
      reload: list.refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = asset.holderName ?? asset.departmentName;
    return AppListRow(
      key: ValueKey(asset.id),
      leading: IconBox(
        icon: asset.specType.icon,
        colors: asset.specType.colors(Theme.of(context).brightness),
        heroTag: assetHeroTag(asset.id),
      ),
      title: asset.title,
      details:
          '${asset.assetTag} · ${asset.categoryName}'
          '${user == null ? '' : '\n$user'}',
      trailing: StatusChip.asset(asset.status),
      // Kilitli cihazda ve yetkisiz rolde seçilebilecek durum yoktur, satır kaymaz (K19).
      swipeAction: selectableStatuses(role, asset.status).isEmpty
          ? null
          : RowSwipeAction(
              icon: AppIcons.swapHoriz,
              label: 'Durumu değiştir',
              module: AppModule.assets,
              onTriggered: () => _changeStatus(context),
            ),
      onTap: () => _open(context),
    );
  }
}
