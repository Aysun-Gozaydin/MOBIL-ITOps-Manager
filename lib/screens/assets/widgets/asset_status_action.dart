import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_detail_provider.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/status_chip.dart';

/// "Durum değiştir" düğmesi, seçim listesi ve emekliye ayırma onayı (FR-19, NFR-08).
/// Durum elle değiştirilemiyorsa düğme kapalıdır ve nedeni altında yazar.
class AssetStatusAction extends StatelessWidget {
  const AssetStatusAction({super.key, required this.role});

  final UserRole role;

  Future<void> _change(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset!;
    final target = await showModalBottomSheet<AssetStatus>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) =>
          _StatusSheet(options: selectableStatuses(role, asset.status)),
    );
    if (target == null || !context.mounted) return;
    if (target == AssetStatus.retired) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Cihaz emekliye ayrılsın mı?',
        message:
            '${asset.assetTag} bir daha zimmetlenemez ve bu işlem geri '
            'alınamaz. Geçmiş kayıtları korunur.',
        confirmLabel: 'Emekliye ayır',
        isDestructive: true,
      );
      if (!confirmed) return;
    }
    final error = await detail.changeStatus(target);
    if (!context.mounted || error?.type == AppErrorType.sessionExpired) return;
    if (error == null) {
      showMessage(context, 'Kaydedildi');
    } else if (error.type == AppErrorType.conflict) {
      // Cihaz bu sırada başkası tarafından değiştirilmiş: güncel hali yüklenir.
      await showConflictDialog(context, error.message);
      await detail.refresh();
    } else {
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final lockReason = statusLockReason(detail.asset!.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.xs,
      children: [
        OutlinedButton.icon(
          onPressed: lockReason != null || detail.isChanging
              ? null
              : () => _change(context),
          icon: const Icon(AppIcons.swapHoriz),
          label: const Text('Durum değiştir'),
        ),
        if (lockReason != null)
          Text(lockReason, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _StatusSheet extends StatelessWidget {
  const _StatusSheet({required this.options});

  final List<AssetStatus> options;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              'Yeni durum',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final status in options)
            ListTile(
              title: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusChip.asset(status),
              ),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => Navigator.pop(context, status),
            ),
        ],
      ),
    ),
  );
}
