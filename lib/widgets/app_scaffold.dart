import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/app_menu.dart';
import '../core/app_theme.dart';
import '../core/permissions.dart';
import '../models/enums.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_badge_provider.dart';

/// Kök sayfaların çerçevesi: telefonda alt menü, 600 dp ve üstünde sol yan ray (FR-09, docs/05).
class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.shell});

  /// Açık sekmenin sayfası; sekmelerin durumunu go_router korur.
  final StatefulNavigationShell shell;

  static final _homeIndex = tabSections.indexOf(AppSection.home);

  /// Android geri tuşu sekmenin kökünde Ana sayfaya döner, Ana sayfada uygulamadan çıkar (docs/05).
  /// Üstte açık detay, form veya panel varsa tuş önce onlara gider, buraya ulaşmaz.
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: shell.currentIndex == _homeIndex,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) shell.goBranch(_homeIndex);
    },
    child: _aboveFab(context),
  );

  /// Mesaj şeridini bu dıştaki [Scaffold] gösterir ve sekmenin yüzen düğmesini bilmez; düğmesi olan
  /// sekmede şerit düğmenin üstüne çıkar.
  Widget _aboveFab(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    final createAction = switch (tabSections[shell.currentIndex]) {
      AppSection.assets => AppAction.assetCreate,
      AppSection.tickets => AppAction.ticketCreate,
      _ => null,
    };
    if (role == null || createAction == null || !can(role, createAction)) {
      return _frame(context);
    }
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        snackBarTheme: theme.snackBarTheme.copyWith(
          insetPadding: const EdgeInsets.fromLTRB(
            AppSizes.lg,
            0,
            AppSizes.lg,
            AppSizes.fabClearance,
          ),
        ),
      ),
      child: _frame(context),
    );
  }

  Widget _frame(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();

    final sections = bottomMenuFor(role);
    final selectedIndex = sections.indexOf(tabSections[shell.currentIndex]);
    void open(int index) {
      final badge = context.read<NotificationBadgeProvider>();
      switch (sections[index]) {
        case AppSection.notifications:
          badge.refreshAll();
        case AppSection.assets || AppSection.tickets:
          // Açık duran liste yeniden yüklenmez. Bu küçük istek sunucuya ulaşamazsa liste çevrimdışı
          // olduğunu anlar (FR-63).
          badge.refresh();
        default:
      }
      final branch = tabSections.indexOf(sections[index]);
      // Açık sekmeye yeniden dokunulursa sekmenin ilk sayfasına dönülür.
      shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
    }

    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: open,
          destinations: [
            for (final section in sections)
              NavigationDestination(
                icon: _MenuIcon(section),
                selectedIcon: _MenuIcon(section, isSelected: true),
                label: section.label(role),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            // Yatay telefonda yükseklik azdır, ray kaydırılabilir.
            scrollable: true,
            labelType: NavigationRailLabelType.all,
            selectedIndex: selectedIndex,
            onDestinationSelected: open,
            destinations: [
              for (final section in sections)
                NavigationRailDestination(
                  icon: _MenuIcon(section),
                  selectedIcon: _MenuIcon(section, isSelected: true),
                  label: Text(section.label(role)),
                ),
            ],
          ),
          const VerticalDivider(width: AppSizes.hairline),
          Expanded(
            // Soldaki çentik boşluğunu ray zaten kullandı; sayfa yeniden eklemesin.
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: true,
              child: shell,
            ),
          ),
        ],
      ),
    );
  }
}

/// Menü ikonu; Bildirimler'de okunmamış sayısını rozetle gösterir (FR-42).
class _MenuIcon extends StatelessWidget {
  const _MenuIcon(this.section, {this.isSelected = false});

  final AppSection section;

  /// Seçili sekmede aynı ikonun dolu hali.
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(section.icon, fill: isSelected ? 1 : 0);
    if (section != AppSection.notifications) return icon;
    final unread = context.watch<NotificationBadgeProvider>().unread;
    return Badge(
      isLabelVisible: unread > 0,
      label: Text(
        unread > 99 ? '99+' : '$unread',
        semanticsLabel: '$unread okunmamış bildirim',
      ),
      child: icon,
    );
  }
}
