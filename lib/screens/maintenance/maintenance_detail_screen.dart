import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/enums.dart';
import '../../models/maintenance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/maintenance_detail_provider.dart';
import '../../repositories/maintenance_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_chip.dart';
import 'widgets/maintenance_action_bar.dart';
import 'widgets/maintenance_sections.dart';

/// Ekran 15: Bakım detayı, işlemleri ve durum geçmişi (FR-37, FR-39, FR-40).
class MaintenanceDetailScreen extends StatelessWidget {
  const MaintenanceDetailScreen({
    super.key,
    required this.maintenanceId,
    this.icon,
  });

  final int maintenanceId;

  /// Listeden gelen durum ikonu: kutu detay yüklenmeden yerine uçar.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => MaintenanceDetailProvider(
        repository: context.read<MaintenanceRepository>(),
        maintenanceId: maintenanceId,
      )..load(),
      child: _MaintenanceDetailView(role: role, icon: icon),
    );
  }
}

class _MaintenanceDetailView extends StatelessWidget {
  const _MaintenanceDetailView({required this.role, required this.icon});

  final UserRole role;
  final IconData? icon;

  Future<void> _refresh(BuildContext context) async {
    final error = await context.read<MaintenanceDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  void _goBack(BuildContext context) => context.canPop()
      ? context.pop()
      : context.go(AppSection.maintenance.route);

  Widget _badge(int id, IconData? icon) => ModuleBadge(
    module: AppModule.maintenance,
    icon: icon ?? AppIcons.build,
    heroId: id,
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaintenanceDetailProvider>();
    final detail = provider.detail;
    final error = provider.error;
    final isUnreachable =
        error?.type == AppErrorType.notFound ||
        error?.type == AppErrorType.forbidden;
    return Scaffold(
      appBar: AppBar(title: Text('Bakım #${provider.maintenanceId}')),
      bottomNavigationBar:
          detail != null && can(role, AppAction.maintenanceChangeStatus)
          ? MaintenanceActionBar(item: detail.item, role: role)
          : null,
      body: isUnreachable
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: error!.message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => _goBack(context),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: provider.status,
              error: error,
              onRetry: provider.load,
              loading: SkeletonDetail(
                badge: _badge(provider.maintenanceId, icon),
              ),
              builder: (context) => _content(context, detail!),
            ),
    );
  }

  Widget _content(BuildContext context, MaintenanceDetail detail) {
    final item = detail.item;
    return AppRefresh(
      module: AppModule.maintenance,
      onRefresh: () => _refresh(context),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.lg,
            children: [
              GradientHeader(
                module: AppModule.maintenance,
                leading: _badge(
                  item.id,
                  StatusChip.maintenanceIconOf(
                    item.status,
                    isOverdue: item.isOverdue,
                  ),
                ),
                title: item.assetModel,
                subtitle: '${item.assetTag} · ${item.type.label}',
                footer: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusChip.maintenance(
                    item.status,
                    isOverdue: item.isOverdue,
                  ),
                ),
              ),
              MaintenanceSections(detail: detail),
            ],
          ),
        ),
      ),
    );
  }
}
