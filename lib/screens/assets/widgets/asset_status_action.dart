import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_icons.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_detail_provider.dart';
import 'asset_status_flow.dart';

/// Detaydaki birincil işlem (FR-19). Durum elle değiştirilemiyorsa düğmenin yerinde nedeni yazar.
class AssetStatusAction extends StatelessWidget {
  const AssetStatusAction({super.key, required this.role});

  final UserRole role;

  void _change(BuildContext context) {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset!;
    changeAssetStatus(
      context,
      role: role,
      assetTag: asset.assetTag,
      current: asset.status,
      change: detail.changeStatus,
      reload: detail.refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final lockReason = statusLockReason(detail.asset!.status);
    if (lockReason != null) {
      return Text(lockReason, style: Theme.of(context).textTheme.bodySmall);
    }
    return FilledButton.icon(
      onPressed: detail.isChanging ? null : () => _change(context),
      icon: const Icon(AppIcons.swapHoriz),
      label: const Text('Durumu değiştir'),
    );
  }
}
