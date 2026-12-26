import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../core/view_status.dart';
import '../../models/asset.dart';
import '../../models/enums.dart';
import '../../providers/asset_list_provider.dart';
import '../../providers/asset_list_request.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/centered_content.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/status_chip.dart';
import 'widgets/asset_filter_bar.dart';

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
        role: role,
        // Ana sayfa kartıyla açıldıysa istenen filtre (FR-12).
        status: context.read<AssetListRequest>().take(),
      )..load(),
      child: _AssetListView(
        title: AppSection.assets.label(role),
        canCreate: can(role, AppAction.assetCreate),
      ),
    );
  }
}

class _AssetListView extends StatefulWidget {
  const _AssetListView({required this.title, required this.canCreate});

  final String title;
  final bool canCreate;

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

  Future<void> _refresh() async {
    final error = await context.read<AssetListProvider>().refresh();
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (mounted) showMessage(context, error.message);
  }

  void _openForm() => context.push('${AppSection.assets.route}/new');

  void _clearFilters() {
    _search.clear();
    context.read<AssetListProvider>().clearFilters();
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
            onPressed: () => context.push('${AppSection.assets.route}/scan'),
          ),
        ],
      ),
      floatingActionButton: widget.canCreate
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(AppIcons.add),
              label: const Text('Cihaz ekle'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        // Arama ve filtreler listeyle birlikte kayar: yatay ekranda klavye açılınca taşma olmaz.
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (list.showsAll)
              SliverToBoxAdapter(
                child: CenteredContent(
                  child: AssetFilterBar(
                    searchController: _search,
                    searchFocus: _searchFocus,
                  ),
                ),
              ),
            if (list.status == ViewStatus.data)
              ..._listSlivers(list)
            else
              SliverFillRemaining(
                child: AsyncView(
                  status: list.status,
                  error: list.error,
                  onRetry: list.load,
                  emptyIcon: AppIcons.devices,
                  emptyMessage: !list.showsAll
                      ? 'Üzerinize zimmetli cihaz yok'
                      : list.isFiltered
                      ? 'Aramanızla eşleşen kayıt yok'
                      : 'Henüz cihaz yok',
                  emptyAction: list.isFiltered
                      ? FilledButton.tonal(
                          onPressed: _clearFilters,
                          child: const Text('Filtreleri temizle'),
                        )
                      : null,
                  builder: (context) => const SizedBox.shrink(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _listSlivers(AssetListProvider list) => [
    if (list.showsAll)
      SliverToBoxAdapter(
        child: CenteredContent(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenPadding,
              vertical: AppSizes.sm,
            ),
            // Ana sayfadaki "Toplam cihaz" emeklileri saymaz; fark burada açıklanır.
            child: Text(
              list.statusFilter == null
                  ? '${list.total} cihaz (emekliler dahil)'
                  : '${list.total} cihaz',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
    SliverSafeArea(
      top: false,
      // Son satır "Cihaz ekle" düğmesinin altında kalmasın.
      minimum: EdgeInsets.only(
        bottom: widget.canCreate ? AppSizes.fabClearance : 0,
      ),
      sliver: SliverList.builder(
        itemCount: list.items.length + (list.hasMore ? 1 : 0),
        itemBuilder: (context, index) => CenteredContent(
          child: index < list.items.length
              ? _AssetTile(asset: list.items[index])
              : _NextPage(
                  // Her sayfadan sonra yeni bir satırdır, böylece sonraki sayfayı yeniden ister.
                  key: ValueKey(list.items.length),
                  error: list.loadMoreError,
                  load: list.loadMore,
                ),
        ),
      ),
    ),
  ];
}

class _AssetTile extends StatelessWidget {
  const _AssetTile({required this.asset});

  final AssetListItem asset;

  @override
  Widget build(BuildContext context) {
    final user = asset.holderName ?? asset.departmentName;
    return ListTile(
      title: Text(asset.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${asset.assetTag} · ${asset.categoryName}'
        '${user == null ? '' : '\n$user'}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: user != null,
      trailing: StatusChip.asset(asset.status),
      onTap: () {
        // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
        FocusManager.instance.primaryFocus?.unfocus();
        context.push('${AppSection.assets.route}/${asset.id}');
      },
    );
  }
}

/// Listenin son satırı: ekrana yaklaşınca sonraki sayfayı ister (NFR-09).
class _NextPage extends StatefulWidget {
  const _NextPage({super.key, required this.error, required this.load});

  final AppException? error;
  final Future<void> Function({bool retry}) load;

  @override
  State<_NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<_NextPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    return Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Center(
        child: error == null
            ? const CircularProgressIndicator()
            : Column(
                spacing: AppSizes.sm,
                children: [
                  Text(error.message, textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: () => widget.load(retry: true),
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
      ),
    );
  }
}
