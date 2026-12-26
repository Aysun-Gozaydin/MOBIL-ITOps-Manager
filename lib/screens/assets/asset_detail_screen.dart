import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/asset.dart';
import '../../models/enums.dart';
import '../../providers/asset_detail_provider.dart';
import '../../providers/asset_timeline_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/status_chip.dart';
import 'widgets/asset_detail_sections.dart';
import 'widgets/asset_status_action.dart';

/// Ekran 6: Cihaz detayı. Çalışan yalnızca kendi cihazını, fiyat bilgisi olmadan görür (FR-16).
class AssetDetailScreen extends StatelessWidget {
  const AssetDetailScreen({super.key, required this.assetId});

  final int assetId;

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
          )..load(),
        ),
        // Yalnızca bölümü gösterilen rolde oluşur; EMPLOYEE'de istek hiç gitmez.
        ChangeNotifierProvider(
          create: (context) => AssetTimelineProvider(
            repository: context.read<AssetRepository>(),
            assetId: assetId,
          )..load(),
        ),
      ],
      child: _AssetDetailView(role: role),
    );
  }
}

class _AssetDetailView extends StatelessWidget {
  const _AssetDetailView({required this.role});

  final UserRole role;

  Future<void> _refresh(BuildContext context) async {
    if (can(role, AppAction.assetTimeline)) {
      context.read<AssetTimelineProvider>().refresh();
    }
    final error = await context.read<AssetDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  Future<void> _edit(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final updated = await context.push<AssetDetail>(
      '${AppSection.assets.route}/${detail.assetId}/edit',
    );
    if (updated != null) detail.show(updated);
  }

  void _goBack(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppSection.assets.route);

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final asset = detail.asset;
    return Scaffold(
      appBar: AppBar(
        title: Text(asset?.assetTag ?? 'Cihaz'),
        actions: [
          if (asset != null && can(role, AppAction.assetUpdate))
            IconButton(
              tooltip: 'Düzenle',
              icon: const Icon(AppIcons.edit),
              onPressed: () => _edit(context),
            ),
        ],
      ),
      body: detail.error?.type == AppErrorType.notFound
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: detail.error!.message,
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
              builder: (context) => RefreshIndicator(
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
                        Wrap(
                          spacing: AppSizes.md,
                          runSpacing: AppSizes.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              asset!.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            StatusChip.asset(asset.status),
                          ],
                        ),
                        if (can(role, AppAction.assetChangeStatus))
                          AssetStatusAction(role: role),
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
