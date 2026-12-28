import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../core/view_status.dart';
import '../../providers/asset_list_request.dart';
import '../../providers/search_provider.dart';
import '../../providers/ticket_list_request.dart';
import '../../models/ticket_filters.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/maintenance_repository.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/async_view.dart';
import '../../widgets/centered_content.dart';
import '../assets/widgets/asset_tile.dart';
import '../assignments/widgets/assignment_tile.dart';
import '../home/home_content.dart';
import '../maintenance/widgets/maintenance_tile.dart';
import '../tickets/widgets/ticket_tile.dart';
import 'widgets/search_group_card.dart';

/// Ekran 34: Genel arama (FR-71). Yalnızca yönetici ve BT personeli.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SearchProvider(
      assetRepo: context.read<AssetRepository>(),
      ticketRepo: context.read<TicketRepository>(),
      assignmentRepo: context.read<AssignmentRepository>(),
      maintenanceRepo: context.read<MaintenanceRepository>(),
      now: context.read<Clock>(),
    ),
    child: const _SearchView(),
  );
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();
  // Sayfa yazmaya hazır açılır (FR-72).
  final _focus = FocusNode()..requestFocus();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Cihaz ve talep listesi sekmededir: istek nesnesiyle açılır, arama kapanır.
  void _openAssets(String query) {
    context.read<AssetListRequest>().open(null, query: query);
    context.go(AppSection.assets.route);
  }

  void _openTickets(String query) {
    context.read<TicketListRequest>().open(TicketFilters(query: query));
    context.go(AppSection.tickets.route);
  }

  void _push(String location) {
    // Odak aramada kalırsa dönünce klavye yeniden açılır.
    _focus.unfocus();
    context.push(location);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Arama')),
    // Aynı kayıt altta açık kalan listede de olabilir; ikon oraya uçmasın.
    body: HeroMode(
      enabled: false,
      child: CustomScrollView(
        slivers: [
          // Çentik payı sonuçlarla aynı verilir; yoksa kutu sonuçlardan kayık durur.
          SliverSafeArea(
            top: false,
            bottom: false,
            sliver: SliverToBoxAdapter(
              child: CenteredContent(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.screenPadding,
                    AppSizes.sm,
                    AppSizes.screenPadding,
                    AppSizes.lg,
                  ),
                  child: AppSearchBar.field(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: context.read<SearchProvider>().setQuery,
                    hint: 'Cihaz, talep, etiket ara…',
                    helper: 'Etiket, model, talep başlığı veya kişi',
                  ),
                ),
              ),
            ),
          ),
          _results(context),
        ],
      ),
    ),
  );

  Widget _results(BuildContext context) {
    final search = context.watch<SearchProvider>();
    if (search.query.isEmpty) {
      return const SliverFillRemaining(
        child: StatusMessage(
          icon: AppIcons.search,
          message: 'Aramak için en az 2 karakter yazın',
        ),
      );
    }
    if (search.networkError case final error?) {
      return SliverFillRemaining(
        child: AsyncView(
          status: ViewStatus.error,
          error: error,
          onRetry: search.retryAll,
          builder: (_) => const SizedBox.shrink(),
        ),
      );
    }
    if (search.isEmpty) {
      return const SliverFillRemaining(
        child: StatusMessage(
          icon: AppIcons.search,
          illustration: IllustrationKind.noResults,
          message: 'Aramanızla eşleşen kayıt yok',
          hint: 'Aramayı kısaltın veya başka bir kelime deneyin.',
        ),
      );
    }
    return SliverSafeArea(
      top: false,
      sliver: SliverToBoxAdapter(
        child: CenteredContent(
          maxWidth: AppSizes.wideBreakpoint,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              0,
              AppSizes.screenPadding,
              AppSizes.lg,
            ),
            child: _columns(context, _cards(search)),
          ),
        ),
      ),
    );
  }

  /// Sonucu olmayan grup gösterilmez.
  List<Widget> _cards(SearchProvider search) => [
    if (search.assets.status != ViewStatus.empty)
      SearchGroupCard(
        name: 'Cihazlar',
        icon: AppIcons.devices,
        module: AppModule.assets,
        group: search.assets,
        onRetry: () => search.retry(search.assets),
        onSeeAll: () => _openAssets(search.query),
        itemBuilder: (asset) => AssetTile(asset: asset),
      ),
    if (search.tickets.status != ViewStatus.empty)
      SearchGroupCard(
        name: 'Talepler',
        icon: AppIcons.confirmationNumber,
        module: AppModule.tickets,
        group: search.tickets,
        onRetry: () => search.retry(search.tickets),
        onSeeAll: () => _openTickets(search.query),
        itemBuilder: (ticket) =>
            TicketTile(ticket: ticket, showsRequester: true),
      ),
    if (search.assignments.status != ViewStatus.empty)
      SearchGroupCard(
        name: 'Zimmetler',
        icon: AppIcons.assignmentInd,
        module: AppModule.assignments,
        group: search.assignments,
        onRetry: () => search.retry(search.assignments),
        onSeeAll: () => _push(AppRoutes.assignmentsSearch(search.query)),
        itemBuilder: (assignment) =>
            AssignmentTile(assignment: assignment, showsEmployee: true),
      ),
    if (search.maintenance.status != ViewStatus.empty)
      SearchGroupCard(
        name: 'Bakımlar',
        icon: AppIcons.build,
        module: AppModule.maintenance,
        group: search.maintenance,
        onRetry: () => search.retry(search.maintenance),
        onSeeAll: () => _push(AppRoutes.maintenanceSearch(search.query)),
        itemBuilder: (item) => MaintenanceTile(item: item),
      ),
  ];

  static Widget _columns(BuildContext context, List<Widget> cards) {
    Widget column(Iterable<Widget> cards) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.lg,
      children: [...cards],
    );
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return column(cards);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        for (final side in [0, 1])
          Expanded(
            child: column([
              for (final (i, card) in cards.indexed)
                if (i % 2 == side) card,
            ]),
          ),
      ],
    );
  }
}
