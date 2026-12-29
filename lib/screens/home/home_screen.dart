import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_badge_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/maintenance_repository.dart';
import '../../repositories/report_repository.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/titleless_page.dart';
import 'widgets/home_header.dart';
import 'widgets/stat_card_grid.dart';
import 'widgets/summary_cards.dart';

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
                      ? MySummaryCards(summary: mine)
                      : OrgSummaryCards(summary: organization!),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
