import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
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
import '../../services/list_cache.dart';
import '../../widgets/aligned_app_bar.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import 'widgets/asset_filter_bar.dart';
import 'widgets/asset_status_flow.dart';
import 'widgets/asset_tile.dart';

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
      create: (context) {
        // Ana sayfa kartının veya genel aramanın istediği süzgeç (FR-12, FR-71).
        final asked = context.read<AssetListRequest>().take();
        return AssetListProvider(
          repository: context.read<AssetRepository>(),
          categoryRepo: context.read<CategoryRepository>(),
          role: role,
          relatedChanges: Listenable.merge([
            context.read<AssignmentRepository>().changes,
            context.read<MaintenanceRepository>().changes,
          ]),
          status: asked.status,
          query: asked.query,
          cache: context.read<ListCache>(),
        )..load();
      },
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
  final _scroll = ScrollController();
  late final AssetListRequest _request;

  @override
  void initState() {
    super.initState();
    _request = context.read<AssetListRequest>()..addListener(_applyRequest);
    _search.text = context.read<AssetListProvider>().query;
  }

  /// Sekme açık kaldığı için ekran yeniden kurulmaz; yeni kart isteği burada uygulanır.
  void _applyRequest() {
    final (:status, :query) = _request.take();
    _search.text = query;
    // Önceki liste kaydırılmış olabilir; etkin filtre görünsün diye başa dönülür.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<AssetListProvider>().applyFilters((
      query: query,
      status: status,
      category: null,
    ));
  }

  @override
  void dispose() {
    _request.removeListener(_applyRequest);
    _search.dispose();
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

  void _changeStatus(AssetListItem asset) {
    FocusManager.instance.primaryFocus?.unfocus();
    final list = context.read<AssetListProvider>();
    changeAssetStatus(
      context,
      role: widget.role,
      assetTag: asset.assetTag,
      current: asset.status,
      change: (status) => list.changeStatus(asset.id, status),
      reload: list.refresh,
    );
  }

  /// Kilitli cihazda ve yetkisiz rolde seçilebilecek durum yoktur, satır kaymaz (K19).
  /// İnternet yokken de kaymaz (FR-63).
  RowSwipeAction? _swipeAction(
    AssetListItem asset, {
    required bool isOffline,
  }) => isOffline || selectableStatuses(widget.role, asset.status).isEmpty
      ? null
      : RowSwipeAction(
          icon: AppIcons.swapHoriz,
          label: 'Durumu değiştir',
          module: AppModule.assets,
          onTriggered: () => _changeStatus(asset),
        );

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssetListProvider>();
    return Scaffold(
      appBar: AlignedAppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'QR / barkod okut',
            icon: const Icon(AppIcons.qrCodeScanner),
            // Okutulan kod sunucuda aranır. Kapalı görünür ama basılır: nedenini söyler (FR-63).
            color: list.isOffline
                ? Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: AppSizes.disabledOpacity)
                : null,
            onPressed: list.isOffline
                ? () =>
                      showMessage(context, 'QR okutma internet gelince açılır.')
                : () => _openPage(AppRoutes.assetScan),
          ),
        ],
      ),
      floatingActionButton: widget.canCreate
          ? ModuleFab(
              module: AppModule.assets,
              icon: AppIcons.add,
              label: 'Cihaz ekle',
              onPressed: list.isOffline
                  ? null
                  : () => _openPage(AppRoutes.assetNew),
            )
          : null,
      body: PagedListView(
        list: list,
        module: AppModule.assets,
        scrollController: _scroll,
        hasFab: widget.canCreate,
        filterBar: list.showsAll
            ? AssetFilterBar(searchController: _search)
            : null,
        // Ana sayfadaki "Toplam cihaz" emeklileri saymaz; fark burada açıklanır.
        totalText: !list.showsAll
            ? null
            : list.statusFilter == null
            ? '${list.total} cihaz (emekliler dahil)'
            : '${list.total} cihaz',
        empty: _emptyInfo(list),
        itemBuilder: (asset) => AssetTile(
          key: ValueKey(asset.id),
          asset: asset,
          swipeAction: _swipeAction(asset, isOffline: list.isOffline),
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
        onPressed: list.isOffline ? null : _clearFilters,
        child: const Text('Filtreleri temizle'),
      ),
    );
  }
}
