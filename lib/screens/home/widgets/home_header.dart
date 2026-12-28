import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_router.dart';
import '../../../core/app_theme.dart';
import '../../../core/permissions.dart';
import '../../../core/view_status.dart';
import '../../../models/user.dart';
import '../../../providers/asset_list_request.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/gradient_header.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/quick_actions.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/skeleton.dart';
import '../home_content.dart';

/// Selamlama, özet ve başlığa binen arama çubuğu (FR-72, FR-73).
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final now = context.read<Clock>()();
    final searchesAll = can(user.role, AppAction.assetListAll);
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.searchOverlap),
          child: GradientHeader(
            title: '${greetingFor(now)}, ${user.firstName}',
            subtitle: headerDetails(user.role, now),
            leading: InitialsAvatar(name: user.fullName, onGradient: true),
            footer: _SummaryLine(user: user),
            bottomInset: AppSizes.searchOverlap,
          ),
        ),
        Positioned(
          left: AppSizes.lg,
          right: AppSizes.lg,
          bottom: 0,
          child: AppSearchBar.link(
            // Talepler genel aramayla (FR-71) gelene kadar yazıda geçmez.
            hint: searchesAll ? 'Cihaz veya etiket ara…' : 'Cihaz etiketi ara…',
            onTap: () {
              if (searchesAll) {
                context.read<AssetListRequest>().openSearch();
                context.go(AppSection.assets.route);
              } else {
                context.push(AppRoutes.assetTypeCode);
              }
            },
            trailing: IconButton(
              tooltip: 'QR / barkod okut',
              color: Theme.of(context).colorScheme.primary,
              onPressed: () => context.push(AppRoutes.assetScan),
              icon: const Icon(AppIcons.qrCodeScanner),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final text = dashboard.status == ViewStatus.error
        ? null
        : summaryLine(
            user.role,
            mine: dashboard.mine,
            organization: dashboard.organization,
          );
    if (text != null) {
      return Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: ModulePalette.onGradient),
      );
    }
    // Işık hareketi yalnızca kartların iskeletindedir; burada yer sabit tutulur.
    return dashboard.status == ViewStatus.loading
        ? SkeletonBox(
            widthFactor: 0.6,
            color: ModulePalette.onGradient.withValues(alpha: 0.24),
          )
        : const SizedBox.shrink();
  }
}

/// Role göre hızlı işlemler (FR-74). İkiden azsa şerit gösterilmez.
/// Her modül kendi işlemini, ekranı çalışır olunca buraya ekler: Bakım planla (Adım 12).
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final actions = [
      if (can(user.role, AppAction.assetView))
        QuickAction(
          icon: AppIcons.qrCodeScanner,
          label: 'QR okut',
          module: AppModule.general,
          onTap: () => context.push(AppRoutes.assetScan),
        ),
      if (can(user.role, AppAction.assetCreate))
        QuickAction(
          icon: AppIcons.add,
          label: 'Cihaz ekle',
          module: AppModule.assets,
          onTap: () => context.push(AppRoutes.assetNew),
        ),
      if (can(user.role, AppAction.ticketCreate))
        QuickAction(
          icon: AppIcons.confirmationNumber,
          label: 'Talep aç',
          module: AppModule.tickets,
          onTap: () => context.push(AppRoutes.ticketNew),
        ),
      if (can(user.role, AppAction.assignmentCreate))
        QuickAction(
          icon: AppIcons.assignmentInd,
          label: 'Zimmetle',
          module: AppModule.assignments,
          onTap: () => context.push(AppRoutes.assignmentNew),
        ),
      if (can(user.role, AppAction.maintenanceCreate))
        QuickAction(
          icon: AppIcons.build,
          label: 'Bakım planla',
          module: AppModule.maintenance,
          onTap: () => context.push(AppRoutes.maintenanceNew),
        ),
    ];
    if (actions.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.sm,
        children: [
          const SectionHeader(title: 'Hızlı işlemler'),
          QuickActions(actions: actions),
        ],
      ),
    );
  }
}
