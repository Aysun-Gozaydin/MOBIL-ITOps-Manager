import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/app_menu.dart';
import '../core/app_theme.dart';
import '../core/permissions.dart';
import '../models/enums.dart';
import '../providers/auth_provider.dart';

/// Kök sayfaların çerçevesi: telefonda alt menü, 600 dp ve üstünde sol yan ray (FR-09, docs/05).
class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.shell});

  /// Açık sekmenin sayfası; sekmelerin durumunu go_router korur.
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();

    final sections = bottomMenuFor(role);
    final selectedIndex = sections.indexOf(tabSections[shell.currentIndex]);
    void open(int index) {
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
                icon: Icon(section.icon),
                selectedIcon: Icon(section.selectedIcon),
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
                  icon: Icon(section.icon),
                  selectedIcon: Icon(section.selectedIcon),
                  label: Text(section.label(role)),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }
}
