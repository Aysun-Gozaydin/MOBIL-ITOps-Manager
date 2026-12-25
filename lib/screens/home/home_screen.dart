import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/dashboard_summary.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../providers/asset_list_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_badge_provider.dart';
import '../../repositories/report_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import 'widgets/summary_card.dart';

/// Ekran 4: Ana sayfa. Kartlar role göre değişir (FR-10, FR-11, FR-12).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((auth) => auth.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => DashboardProvider(
        repository: context.read<ReportRepository>(),
        role: user.role,
      )..load(),
      child: _HomeView(user: user),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView({required this.user});

  final User user;

  void _reload(BuildContext context) {
    context.read<NotificationBadgeProvider>().refresh();
    context.read<DashboardProvider>().load();
  }

  Future<void> _refresh(BuildContext context) async {
    context.read<NotificationBadgeProvider>().refresh();
    final error = await context.read<DashboardProvider>().refresh();
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final mine = dashboard.mine;
    final organization = dashboard.organization;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(AppSection.home.label(user.role))),
      body: AsyncView(
        status: dashboard.status,
        error: dashboard.error,
        onRetry: () => _reload(context),
        emptyMessage: organization != null
            ? 'Kurumda henüz kayıt yok'
            : 'Üzerinize kayıtlı cihaz veya talep yok',
        emptyAction: FilledButton.tonalIcon(
          onPressed: () => _reload(context),
          icon: const Icon(Icons.refresh),
          label: const Text('Yenile'),
        ),
        builder: (context) => RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: SingleChildScrollView(
            // İçerik ekrana sığsa da aşağı çekilebilsin.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.lg,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Merhaba, ${user.firstName}',
                      style: textTheme.titleLarge,
                    ),
                    Text(user.role.label, style: textTheme.bodyMedium),
                  ],
                ),
                if (mine != null) _MySummaryCards(summary: mine),
                if (organization != null)
                  _OrgSummaryCards(summary: organization),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartın hedefi alt menüdeyse o sekmeye geçilir, değilse sayfa üstte açılır (FR-12).
VoidCallback _opener(BuildContext context, AppSection section) =>
    () => tabSections.contains(section)
    ? context.go(section.route)
    : context.push(section.route);

/// Çalışanın kendi özeti (FR-10).
class _MySummaryCards extends StatelessWidget {
  const _MySummaryCards({required this.summary});

  final MySummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.lg,
      children: [
        if (summary.pendingAcknowledgements > 0)
          Card(
            color: colors.tertiaryContainer,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              iconColor: colors.onTertiaryContainer,
              textColor: colors.onTertiaryContainer,
              leading: const Icon(Icons.assignment_late_outlined),
              title: Text(
                '${summary.pendingAcknowledgements} cihaz teslim onayınızı '
                'bekliyor',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _opener(context, AppSection.assignments),
            ),
          ),
        SummaryCardGrid(
          cards: [
            SummaryCard(
              icon: Icons.devices_outlined,
              count: summary.assets,
              title: 'Cihazlarım',
              onTap: _opener(context, AppSection.assets),
            ),
            SummaryCard(
              icon: Icons.confirmation_number_outlined,
              count: summary.openTickets,
              title: 'Açık taleplerim',
              onTap: _opener(context, AppSection.tickets),
            ),
            SummaryCard(
              icon: Icons.history,
              count: summary.totalTickets,
              title: 'Tüm taleplerim',
              onTap: _opener(context, AppSection.tickets),
            ),
          ],
        ),
      ],
    );
  }
}

/// Kurum özeti (FR-11).
class _OrgSummaryCards extends StatelessWidget {
  const _OrgSummaryCards({required this.summary});

  final OrgSummary summary;

  @override
  Widget build(BuildContext context) {
    VoidCallback openAssets(AssetStatus? status) => () {
      context.read<AssetListRequest>().open(status);
      context.go(AppSection.assets.route);
    };
    final openTickets = _opener(context, AppSection.tickets);
    final openMaintenance = _opener(context, AppSection.maintenance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.md,
      children: [
        const _GroupTitle('Cihazlar'),
        SummaryCardGrid(
          cards: [
            SummaryCard(
              icon: Icons.devices_outlined,
              count: summary.totalAssets,
              title: 'Toplam cihaz',
              note: 'Emekli hariç',
              onTap: openAssets(null),
            ),
            SummaryCard(
              icon: Icons.check_circle_outline,
              count: summary.availableAssets,
              title: 'Müsait',
              onTap: openAssets(AssetStatus.available),
            ),
            SummaryCard(
              icon: Icons.assignment_ind_outlined,
              count: summary.assignedAssets,
              title: 'Zimmetli',
              onTap: openAssets(AssetStatus.assigned),
            ),
            SummaryCard(
              icon: Icons.build_outlined,
              count: summary.maintenanceAssets,
              title: 'Bakımda',
              onTap: openAssets(AssetStatus.inMaintenance),
            ),
            SummaryCard(
              icon: Icons.report_problem_outlined,
              count: summary.faultyAssets,
              title: 'Arızalı',
              isAlert: true,
              onTap: openAssets(AssetStatus.faulty),
            ),
          ],
        ),
        const _GroupTitle('Talepler'),
        SummaryCardGrid(
          cards: [
            SummaryCard(
              icon: Icons.confirmation_number_outlined,
              count: summary.openTickets,
              title: 'Açık talep',
              onTap: openTickets,
            ),
            SummaryCard(
              icon: Icons.priority_high,
              count: summary.urgentOpenTickets,
              title: 'Acil talep',
              isAlert: true,
              onTap: openTickets,
            ),
            SummaryCard(
              icon: Icons.person_search_outlined,
              count: summary.unassignedTickets,
              title: 'Atanmamış talep',
              onTap: openTickets,
            ),
          ],
        ),
        const _GroupTitle('Bakım'),
        SummaryCardGrid(
          cards: [
            SummaryCard(
              icon: Icons.event_busy_outlined,
              count: summary.overdueMaintenance,
              title: 'Geciken bakım',
              isAlert: true,
              onTap: openMaintenance,
            ),
            SummaryCard(
              icon: Icons.event_outlined,
              count: summary.upcomingMaintenance,
              title: 'Yaklaşan bakım',
              note: '30 gün içinde',
              onTap: openMaintenance,
            ),
          ],
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
