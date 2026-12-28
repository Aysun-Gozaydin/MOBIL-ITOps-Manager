import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/dashboard_summary.dart';
import '../../models/enums.dart';
import '../../models/ticket_filters.dart';
import '../../models/user.dart';
import '../../providers/asset_list_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_badge_provider.dart';
import '../../providers/ticket_list_request.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/maintenance_repository.dart';
import '../../repositories/report_repository.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/titleless_page.dart';
import 'widgets/home_header.dart';
import 'widgets/stat_card_grid.dart';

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
        // Yeni modül kendi repository'sini buraya ekler (dashboard.md iş kuralı 8).
        changes: Listenable.merge([
          context.read<AssetRepository>().changes,
          context.read<TicketRepository>().changes,
          context.read<AssignmentRepository>().changes,
          context.read<MaintenanceRepository>().changes,
        ]),
      )..load(),
      child: _HomeView(user: user),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.user});

  final User user;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Başka sekme açıkken veya üstte tam sayfa varken Flutter bu sayfanın animasyonlarını durdurur.
    // Aynı bilgi "ana sayfa görünüyor mu?" sorusunun da cevabıdır.
    context.read<DashboardProvider>().setVisible(
      TickerMode.valuesOf(context).enabled,
    );
  }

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
    final user = widget.user;

    return Scaffold(
      body: TitlelessPage(
        name: AppSection.home.label(user.role),
        child: AppRefresh(
          onRefresh: () => _refresh(context),
          child: SingleChildScrollView(
            // İçerik ekrana sığsa da aşağı çekilebilsin.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HomeHeader(user: user),
                HomeQuickActions(user: user),
                const SizedBox(height: AppSizes.xl),
                AsyncView(
                  status: dashboard.status,
                  error: dashboard.error,
                  onRetry: () => _reload(context),
                  loading: const StatCardGridSkeleton(),
                  emptyMessage: organization != null
                      ? 'Kurumda henüz kayıt yok'
                      : 'Üzerinize kayıtlı cihaz veya talep yok',
                  emptyAction: FilledButton.tonalIcon(
                    onPressed: () => _reload(context),
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Yenile'),
                  ),
                  builder: (context) => mine != null
                      ? _MySummaryCards(summary: mine)
                      : _OrgSummaryCards(summary: organization!),
                ),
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

/// Talep listesini önceki filtreleri temizleyerek [filters] ile açar (FR-12).
VoidCallback _openTickets(BuildContext context, TicketFilters filters) => () {
  context.read<TicketListRequest>().open(filters);
  context.go(AppSection.tickets.route);
};

/// Çözülmemiş talepler: kartlardaki "açık" sayısının tanımı.
const _unresolved = TicketFilters(status: TicketStatusFilter.unresolved);

/// Çalışanın kendi özeti (FR-10).
class _MySummaryCards extends StatelessWidget {
  const _MySummaryCards({required this.summary});

  final MySummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(AppModule.assignments);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.lg,
      children: [
        if (summary.pendingAcknowledgements > 0)
          AppCard(
            color: palette.container,
            child: ListTile(
              iconColor: palette.onContainer,
              textColor: palette.onContainer,
              leading: const Icon(AppIcons.assignmentLate),
              title: Text(
                '${summary.pendingAcknowledgements} cihaz teslim onayınızı '
                'bekliyor',
              ),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => context.push(AppRoutes.assignmentsPending),
            ),
          ),
        StatCardGrid(
          cards: [
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.devices,
              count: summary.assets,
              title: 'Cihazlarım',
              openLabel: 'Cihazlarımın listesini aç',
              note: 'Üzerinize zimmetli',
              onTap: _opener(context, AppSection.assets),
            ),
            StatCard(
              module: AppModule.tickets,
              icon: AppIcons.confirmationNumber,
              count: summary.openTickets,
              title: 'Açık taleplerim',
              openLabel: 'Açık taleplerimin listesini aç',
              note: 'Henüz çözülmemiş',
              onTap: _openTickets(context, _unresolved),
            ),
            StatCard(
              module: AppModule.tickets,
              icon: AppIcons.history,
              count: summary.totalTickets,
              title: 'Tüm taleplerim',
              openLabel: 'Bütün taleplerimin listesini aç',
              note: 'Açtığınız bütün talepler',
              onTap: _openTickets(context, const TicketFilters()),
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
    VoidCallback push(String location) =>
        () => context.push(location);
    VoidCallback? seeAll(AppSection section) => switch (section) {
      _ when !sectionsWithList.contains(section) => null,
      AppSection.assets => openAssets(null),
      AppSection.tickets => _openTickets(context, const TicketFilters()),
      AppSection.assignments => push(AppRoutes.assignmentsAll),
      AppSection.maintenance => push(AppRoutes.maintenanceAll),
      _ => _opener(context, section),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.lg,
      children: [
        SectionHeader(title: 'Cihazlar', onSeeAll: seeAll(AppSection.assets)),
        StatCardGrid(
          cards: [
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.devices,
              count: summary.totalAssets,
              title: 'Toplam cihaz',
              openLabel: 'Bütün cihazların listesini aç',
              note: 'Emekli hariç',
              onTap: openAssets(null),
            ),
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.checkCircle,
              count: summary.availableAssets,
              title: 'Müsait',
              openLabel: 'Müsait cihazların listesini aç',
              tone: StatusChip.toneOf(AssetStatus.available),
              note: 'Boştaki ve ortak cihazlar',
              onTap: openAssets(AssetStatus.available),
            ),
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.assignmentInd,
              count: summary.assignedAssets,
              title: 'Zimmetli',
              openLabel: 'Zimmetli cihazların listesini aç',
              tone: StatusChip.toneOf(AssetStatus.assigned),
              note: 'Kullanımda olan cihazlar',
              onTap: openAssets(AssetStatus.assigned),
            ),
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.build,
              count: summary.maintenanceAssets,
              title: 'Bakımda',
              openLabel: 'Bakımdaki cihazların listesini aç',
              tone: StatusChip.toneOf(AssetStatus.inMaintenance),
              note: 'Bakımı süren cihazlar',
              onTap: openAssets(AssetStatus.inMaintenance),
            ),
            StatCard(
              module: AppModule.assets,
              icon: AppIcons.report,
              count: summary.faultyAssets,
              title: 'Arızalı',
              openLabel: 'Arızalı cihazların listesini aç',
              tone: StatusChip.toneOf(AssetStatus.faulty),
              note: 'Onarım bekleyen cihazlar',
              isAlert: true,
              onTap: openAssets(AssetStatus.faulty),
            ),
          ],
        ),
        SectionHeader(
          title: 'Zimmet',
          onSeeAll: seeAll(AppSection.assignments),
        ),
        StatCardGrid(
          cards: [
            StatCard(
              module: AppModule.assignments,
              icon: AppIcons.assignmentInd,
              count: summary.activeAssignments,
              title: 'Aktif zimmet',
              openLabel: 'Aktif zimmetlerin listesini aç',
              // "Zimmetli" kartından farkı: bakımdaki cihazın da sahibi olabilir.
              note: [
                'Bakımdaki cihazlar dahil',
                if (summary.pendingAcknowledgements > 0)
                  '${summary.pendingAcknowledgements} teslim onayı bekliyor',
              ].join('\n'),
              onTap: push(AppRoutes.assignmentsActive),
            ),
          ],
        ),
        SectionHeader(title: 'Talepler', onSeeAll: seeAll(AppSection.tickets)),
        StatCardGrid(
          cards: [
            StatCard(
              module: AppModule.tickets,
              icon: AppIcons.confirmationNumber,
              count: summary.openTickets,
              title: 'Açık talep',
              openLabel: 'Açık taleplerin listesini aç',
              note: 'Henüz çözülmemiş',
              trend: summary.openedPerMonth,
              trendLabel: 'Son 6 ayda açılan',
              onTap: _openTickets(context, _unresolved),
            ),
            StatCard(
              module: AppModule.tickets,
              icon: AppIcons.priorityHigh,
              count: summary.urgentOpenTickets,
              title: 'Acil talep',
              openLabel: 'Acil taleplerin listesini aç',
              note: 'Yüksek veya kritik öncelikli',
              isAlert: true,
              onTap: _openTickets(
                context,
                const TicketFilters(
                  status: TicketStatusFilter.unresolved,
                  priority: TicketPriorityFilter.urgent,
                ),
              ),
            ),
            StatCard(
              module: AppModule.tickets,
              icon: AppIcons.personSearch,
              count: summary.unassignedTickets,
              title: 'Atanmamış talep',
              openLabel: 'Atanmamış taleplerin listesini aç',
              note: 'Sorumlusu belli değil',
              onTap: _openTickets(
                context,
                const TicketFilters(
                  status: TicketStatusFilter.unresolved,
                  assignment: TicketAssignmentFilter.unassigned,
                ),
              ),
            ),
          ],
        ),
        SectionHeader(title: 'Bakım', onSeeAll: seeAll(AppSection.maintenance)),
        StatCardGrid(
          cards: [
            StatCard(
              module: AppModule.maintenance,
              icon: AppIcons.eventBusy,
              count: summary.overdueMaintenance,
              title: 'Geciken bakım',
              openLabel: 'Geciken bakımların listesini aç',
              note: 'Planlanan tarihi geçmiş',
              isAlert: true,
              onTap: push(AppRoutes.maintenanceOverdue),
            ),
            StatCard(
              module: AppModule.maintenance,
              icon: AppIcons.event,
              count: summary.upcomingMaintenance,
              title: 'Yaklaşan bakım',
              openLabel: 'Yaklaşan bakımların listesini aç',
              note: '30 gün içinde',
              onTap: push(AppRoutes.maintenanceUpcoming),
            ),
          ],
        ),
      ],
    );
  }
}
