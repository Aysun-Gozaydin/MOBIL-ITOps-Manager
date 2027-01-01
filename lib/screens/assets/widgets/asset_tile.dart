import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_menu.dart';
import '../../../core/permissions.dart';
import '../../../models/asset.dart';
import '../../../widgets/app_list_row.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/status_chip.dart';

/// Cihaz satırı: cihaz listesi ve genel arama.
class AssetTile extends StatelessWidget {
  const AssetTile({super.key, required this.asset, this.swipeAction});

  final AssetListItem asset;

  /// Yalnızca durumun değiştirilebildiği listede verilir.
  final RowSwipeAction? swipeAction;

  void _open(BuildContext context) {
    // Odak aramada kalırsa detaydan dönünce klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(
      '${AppSection.assets.route}/${asset.id}',
      extra: asset.specType.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = asset.holderName ?? asset.departmentName;
    return AppListRow(
      key: ValueKey(asset.id),
      leading: IconBox(
        icon: asset.specType.icon,
        colors: asset.specType.filledColors(context),
        isLarge: true,
        heroTag: assetHeroTag(asset.id),
      ),
      title: asset.title,
      hasBoldTitle: true,
      details:
          '${asset.assetTag} · ${asset.categoryName}'
          '${user == null ? '' : '\n$user'}',
      trailing: StatusChip.asset(asset.status),
      swipeAction: swipeAction,
      onTap: () => _open(context),
    );
  }
}
