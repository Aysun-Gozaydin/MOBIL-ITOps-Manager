import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/app_router.dart';
import '../../../core/permissions.dart';
import '../../../models/asset.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_detail_provider.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../assignments/widgets/assignment_form_mode.dart';
import 'asset_status_action.dart';

/// Cihaz detayının yönetim çubuğu. Birincil işlem cihazın durumuna göre "Zimmetle", "İade al" veya
/// "Durumu değiştir"dir (docs/modules/assignments.md "Diğer ekranlardaki bağlantılar").
class AssetActionBar extends StatelessWidget {
  const AssetActionBar({super.key, required this.role});

  final UserRole role;

  Future<void> _edit(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final updated = await context.push<AssetDetail>(
      '${AppSection.assets.route}/${detail.assetId}/edit',
    );
    if (updated != null) detail.show(updated);
  }

  /// Kaydedilen iadeyi detay kendisi duyar; kayıt bu sırada başkasınca kapatılmışsa duymaz.
  Future<void> _return(BuildContext context, int assignmentId) async {
    final detail = context.read<AssetDetailProvider>();
    final result = await context.push<AssignmentFormResult>(
      AppRoutes.assignmentReturn(assignmentId),
    );
    if (result != null && result.assignment == null) await detail.refresh();
  }

  Future<void> _openOthers(BuildContext context) async {
    final run = await showAppSheet<void Function(BuildContext)>(
      context: context,
      title: 'İşlemler',
      builder: (sheet) => Column(
        children: [
          for (final (icon, label, run) in [
            (AppIcons.edit, 'Düzenle', _edit),
            (
              AppIcons.swapHoriz,
              'Durumu değiştir',
              (BuildContext context) => startAssetStatusChange(context, role),
            ),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(sheet, run),
            ),
        ],
      ),
    );
    if (run != null && context.mounted) run(context);
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final asset = detail.asset!;
    final edit = OutlinedButton.icon(
      onPressed: () => _edit(context),
      icon: const Icon(AppIcons.edit),
      label: const Text('Düzenle'),
    );
    if (canAssignAsset(role, asset.status, asset.departmentId)) {
      return ActionBar(
        secondary: OutlinedButton(
          onPressed: detail.isChanging ? null : () => _openOthers(context),
          child: const Text('İşlemler'),
        ),
        primary: FilledButton.icon(
          onPressed: detail.isChanging
              ? null
              : () => context.push(AppRoutes.assignmentNewFor(asset.id)),
          icon: const Icon(AppIcons.assignmentInd),
          label: const Text('Zimmetle'),
        ),
      );
    }
    final assignmentId = asset.activeAssignmentId;
    if (asset.status == AssetStatus.assigned &&
        assignmentId != null &&
        can(role, AppAction.assignmentReturn)) {
      return ActionBar(
        secondary: edit,
        primary: FilledButton.icon(
          onPressed: () => _return(context, assignmentId),
          icon: const Icon(AppIcons.assignmentReturn),
          label: const Text('İade al'),
        ),
      );
    }
    return ActionBar(
      secondary: edit,
      primary: AssetStatusAction(role: role),
    );
  }
}
