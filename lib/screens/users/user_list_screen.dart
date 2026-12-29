import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/permissions.dart';
import '../../core/user_rules.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_list_provider.dart';
import '../../repositories/user_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/module_fab.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/status_chip.dart';
import 'widgets/user_filter_bar.dart';

/// Ekran 18: Kullanıcı listesi (FR-48). BT personeli yalnızca görür.
class UserListScreen extends StatelessWidget {
  const UserListScreen({super.key, this.initialFilter});

  /// Adresteki `?filter=`: "pending" onay bekleyenlerle açar.
  final String? initialFilter;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((a) => a.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => UserListProvider(
        repository: context.read<UserRepository>(),
        initialState: AccountState.values.asNameMap()[initialFilter],
      )..load(),
      child: _UserListView(me: user),
    );
  }
}

class _UserListView extends StatefulWidget {
  const _UserListView({required this.me});

  final User me;

  @override
  State<_UserListView> createState() => _UserListViewState();
}

class _UserListViewState extends State<_UserListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(UserFilters filters) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _search.text = filters.query;
    context.read<UserListProvider>().applyFilters(filters);
  }

  void _clearFilters() {
    final previous = context.read<UserListProvider>().filters;
    _show(UserListProvider.noFilters);
    showUndoMessage(
      context,
      'Filtreler temizlendi',
      onUndo: () {
        // Kullanıcı bu sırada listeden çıkmış olabilir.
        if (mounted) _show(previous);
      },
    );
  }

  void _open(String location) {
    // Odak aramada kalırsa dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(location);
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<UserListProvider>();
    final canCreate = can(widget.me.role, AppAction.userCreate);
    return Scaffold(
      floatingActionButton: canCreate
          ? ModuleFab(
              module: AppModule.management,
              icon: AppIcons.personAdd,
              label: 'Hesap aç',
              onPressed: () => _open(AppRoutes.userNew),
            )
          : null,
      appBar: AppBar(title: Text(AppSection.users.label(widget.me.role))),
      body: PagedListView(
        list: list,
        module: AppModule.management,
        scrollController: _scroll,
        hasFab: canCreate,
        filterBar: UserFilterBar(searchController: _search),
        totalText: '${list.total} kullanıcı',
        empty: _emptyInfo(list),
        itemBuilder: (user) => _UserTile(
          key: ValueKey(user.id),
          user: user,
          isMe: user.id == widget.me.id,
          onTap: () => _open(AppRoutes.user(user.id)),
        ),
      ),
    );
  }

  EmptyListInfo _emptyInfo(UserListProvider list) {
    const onlyPending = (query: '', state: AccountState.pending, role: null);
    if (list.filters == onlyPending) {
      return const EmptyListInfo(
        icon: AppIcons.group,
        message: 'Onay bekleyen başvuru yok',
        hint: 'Uygulamadan kayıt olanlar burada görünür.',
      );
    }
    return EmptyListInfo(
      icon: AppIcons.group,
      illustration: IllustrationKind.noResults,
      message: 'Bu ölçütlere uyan kullanıcı yok',
      hint: 'Aramayı kısaltın veya filtreleri kaldırın.',
      action: FilledButton.tonal(
        onPressed: _clearFilters,
        child: const Text('Filtreleri temizle'),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    super.key,
    required this.user,
    required this.isMe,
    required this.onTap,
  });

  final User user;
  final bool isMe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppListRow(
    // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
    leading: ExcludeSemantics(
      child: InitialsAvatar(
        name: user.fullName,
        module: InitialsAvatar.moduleOf(user.role),
      ),
    ),
    title: isMe ? '${user.fullName} (siz)' : user.fullName,
    details: [?user.jobTitle, user.role.label].join(' · '),
    trailing: StatusChip.account(AccountState.of(user)),
    trailingBelowOnPhone: true,
    onTap: onTap,
  );
}
