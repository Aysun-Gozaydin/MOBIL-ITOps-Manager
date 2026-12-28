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
import '../../models/enums.dart';
import '../../providers/asset_detail_provider.dart';
import '../../providers/asset_timeline_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/maintenance_repository.dart';
import '../../widgets/action_bar.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_chip.dart';
import 'widgets/asset_action_bar.dart';
import 'widgets/asset_detail_sections.dart';

/// Ekran 6: Cihaz detayı. Çalışan yalnızca kendi cihazını, fiyat bilgisi olmadan görür (FR-16).
class AssetDetailScreen extends StatelessWidget {
  const AssetDetailScreen({super.key, required this.assetId, this.specType});

  final int assetId;

  /// Listeden gelen cihaz türü: ikon kutusu detay yüklenmeden yerine uçar.
  /// Bilinmiyorsa genel ikon görünür.
  final SpecType? specType;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => AssetDetailProvider(
            repository: context.read<AssetRepository>(),
            assetId: assetId,
            relatedChanges: Listenable.merge([
              context.read<AssignmentRepository>().changes,
              context.read<MaintenanceRepository>().changes,
            ]),
          )..load(),
        ),
        // Yalnızca bölümü gösterilen rolde oluşur; EMPLOYEE'de istek hiç gitmez.
        ChangeNotifierProvider(
          create: (context) => AssetTimelineProvider(
            repository: context.read<AssetRepository>(),
            assetId: assetId,
            relatedChanges: Listenable.merge([
              context.read<AssignmentRepository>().changes,
              context.read<MaintenanceRepository>().changes,
            ]),
          )..load(),
        ),
      ],
      child: _AssetDetailView(role: role, specType: specType),
    );
  }
}

class _AssetDetailView extends StatelessWidget {
  const _AssetDetailView({required this.role, required this.specType});

  final UserRole role;
  final SpecType? specType;

  Future<void> _refresh(BuildContext context) async {
    if (can(role, AppAction.assetTimeline)) {
      context.read<AssetTimelineProvider>().refresh();
    }
    final error = await context.read<AssetDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  Widget _badge(BuildContext context, SpecType? type) {
    final shown = type ?? SpecType.none;
    return IconBox(
      icon: shown.icon,
      colors: shown.colors(Theme.of(context).brightness),
      heroTag: assetHeroTag(context.read<AssetDetailProvider>().assetId),
    );
  }

  void _goBack(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppSection.assets.route);

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final asset = detail.asset;
    final errorType = detail.error?.type;
    final isUnreachable =
        errorType == AppErrorType.notFound ||
        errorType == AppErrorType.forbidden;
    return Scaffold(
      appBar: AppBar(title: Text(asset?.assetTag ?? 'Cihaz')),
      bottomNavigationBar:
          asset != null && can(role, AppAction.assetChangeStatus)
          ? AssetActionBar(role: role)
          // Cihazı yönetemeyen kullanıcı kendi cihazındaki sorunu bildirir (FR-30).
          : asset != null && can(role, AppAction.ticketCreate)
          ? ActionBar(
              primary: FilledButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.ticketNewFor(detail.assetId)),
                icon: const Icon(AppIcons.confirmationNumber),
                label: const Text('Sorun bildir'),
              ),
            )
          : null,
      body: isUnreachable
          ? StatusMessage(
              icon: AppIcons.searchOff,
              // Çalışan bu ekranda yalnızca kendi cihazı olmadığı için 403 alır (örnek: iade ettiği
              // cihazın eski bildirimi).
              message:
                  errorType == AppErrorType.forbidden &&
                      !can(role, AppAction.assetListAll)
                  ? 'Bu cihaz şu anda size zimmetli değil.'
                  : detail.error!.message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => _goBack(context),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: detail.status,
              error: detail.error,
              onRetry: detail.load,
              loading: SkeletonDetail(badge: _badge(context, specType)),
              builder: (context) => AppRefresh(
                module: AppModule.assets,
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
                          module: AppModule.assets,
                          leading: _badge(context, asset!.specType),
                          title: asset.title,
                          subtitle: '${asset.assetTag} · ${asset.categoryName}',
                          footer: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: StatusChip.asset(asset.status),
                          ),
                        ),
                        AssetDetailSections(asset: asset, role: role),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
