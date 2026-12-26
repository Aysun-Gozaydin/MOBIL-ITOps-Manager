import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/enums.dart';
import '../../models/ticket.dart';
import '../../models/ticket_filters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ticket_list_provider.dart';
import '../../providers/ticket_list_request.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/priority_chip.dart';
import '../../widgets/status_chip.dart';
import 'widgets/ticket_filter_bar.dart';

/// Ekran 11: Talep listesi. Yönetici ve BT bütün talepleri, çalışan kendi taleplerini görür
/// (FR-28, FR-29).
class TicketListScreen extends StatelessWidget {
  const TicketListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => TicketListProvider(
        repository: context.read<TicketRepository>(),
        // Ana sayfa kartıyla açıldıysa istenen filtre (FR-12).
        filters: context.read<TicketListRequest>().take(),
      )..load(),
      child: _TicketListView(role: role),
    );
  }
}

class _TicketListView extends StatefulWidget {
  const _TicketListView({required this.role});

  final UserRole role;

  @override
  State<_TicketListView> createState() => _TicketListViewState();
}

class _TicketListViewState extends State<_TicketListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late final TicketListRequest _request;

  bool get _seesAll => can(widget.role, AppAction.ticketAssign);

  @override
  void initState() {
    super.initState();
    _request = context.read<TicketListRequest>()..addListener(_applyRequest);
  }

  /// Sekme açık kaldığı için ekran yeniden kurulmaz; yeni kart isteği burada uygulanır.
  void _applyRequest() => _show(_request.take());

  void _show(TicketFilters filters) {
    // Liste kaydırılmış olabilir; etkin filtre görünsün diye başa dönülür.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _search.text = filters.query;
    context.read<TicketListProvider>().applyFilters(filters);
  }

  @override
  void dispose() {
    _request.removeListener(_applyRequest);
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _clearFilters() {
    final previous = context.read<TicketListProvider>().filters;
    _show(const TicketFilters());
    showUndoMessage(
      context,
      'Filtreler temizlendi',
      onUndo: () {
        // Kullanıcı bu sırada çıkış yapmış olabilir.
        if (mounted) _show(previous);
      },
    );
  }

  void _openForm() {
    // Odak aramada kalırsa dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(AppRoutes.ticketNew);
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<TicketListProvider>();
    final canCreate = can(widget.role, AppAction.ticketCreate);
    return Scaffold(
      appBar: AppBar(title: Text(AppSection.tickets.label(widget.role))),
      floatingActionButton: canCreate
          ? ModuleFab(
              module: AppModule.tickets,
              icon: AppIcons.add,
              label: 'Talep aç',
              onPressed: _openForm,
            )
          : null,
      body: PagedListView(
        list: list,
        module: AppModule.tickets,
        scrollController: _scroll,
        hasFab: canCreate,
        filterBar: TicketFilterBar(
          role: widget.role,
          searchController: _search,
        ),
        totalText: '${list.total} talep',
        empty: _emptyInfo(list),
        itemBuilder: (ticket) => _TicketTile(
          key: ValueKey(ticket.id),
          ticket: ticket,
          showsRequester: _seesAll,
        ),
      ),
    );
  }

  EmptyListInfo _emptyInfo(TicketListProvider list) {
    if (list.isFiltered) {
      return EmptyListInfo(
        icon: AppIcons.confirmationNumber,
        illustration: IllustrationKind.noResults,
        message: 'Aramanızla eşleşen talep yok',
        hint: 'Aramayı kısaltın veya filtreleri kaldırın.',
        action: FilledButton.tonal(
          onPressed: _clearFilters,
          child: const Text('Filtreleri temizle'),
        ),
      );
    }
    return EmptyListInfo(
      icon: AppIcons.confirmationNumber,
      message: _seesAll ? 'Henüz talep yok' : 'Henüz talebiniz yok',
      hint: _seesAll
          ? 'Çalışanların açtığı talepler burada görünür.'
          : 'Bir sorun yaşarsanız buradan bildirin.',
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({
    super.key,
    required this.ticket,
    required this.showsRequester,
  });

  final TicketItem ticket;

  /// Kendi taleplerini gören çalışana açan değil, ilgilenen kişi yazılır.
  final bool showsRequester;

  @override
  Widget build(BuildContext context) {
    final person = showsRequester
        ? ticket.requesterName
        : ticket.assigneeName ?? 'Atanmadı';
    return AppListRow(
      leading: ModuleBadge(
        module: AppModule.tickets,
        icon: ticket.category.icon,
        heroId: ticket.id,
      ),
      title: ticket.title,
      details: '#${ticket.id} · $person\n${ticket.ageText}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSizes.xs,
        children: [
          StatusChip.ticket(ticket.status),
          // Hepsinde yazsa acil olan seçilemezdi.
          if (ticket.priority.isUrgent) PriorityChip(ticket.priority),
        ],
      ),
      onTap: () {
        // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
        FocusManager.instance.primaryFocus?.unfocus();
        context.push(
          '${AppSection.tickets.route}/${ticket.id}',
          extra: ticket.category.name,
        );
      },
    );
  }
}
