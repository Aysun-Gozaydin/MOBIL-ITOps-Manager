import 'package:flutter/material.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/status_chip.dart';

/// Backend yalnızca bu iki durum arasında geri dönebilir (iş kuralı 4).
const _undoable = {AssetStatus.available, AssetStatus.faulty};

/// Durum değiştirmenin tamamı: seçim paneli, emekli onayı, sonuç ve "Geri al" (FR-19, NFR-08).
/// Detaydaki düğme ve listedeki kaydırma aynı akışı kullanır.
Future<void> changeAssetStatus(
  BuildContext context, {
  required UserRole role,
  required String assetTag,
  required AssetStatus current,
  required Future<AppException?> Function(AssetStatus status) change,
  required Future<void> Function() reload,
}) async {
  final target = await showAppSheet<AssetStatus>(
    context: context,
    title: 'Yeni durum',
    builder: (context) => Column(
      children: [
        for (final status in selectableStatuses(role, current))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip.asset(status),
            ),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () {
              AppHaptics.selection();
              Navigator.pop(context, status);
            },
          ),
      ],
    ),
  );
  if (target == null || !context.mounted) return;
  if (target == AssetStatus.retired) {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cihaz emekliye ayrılsın mı?',
      message:
          '$assetTag bir daha zimmetlenemez ve bu işlem geri '
          'alınamaz. Geçmiş kayıtları korunur.',
      confirmLabel: 'Emekliye ayır',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    AppHaptics.warning();
  }
  final error = await change(target);
  if (!context.mounted || error?.type == AppErrorType.sessionExpired) return;
  if (error != null) {
    if (error.type == AppErrorType.conflict) {
      // Cihaz bu sırada başkası tarafından değiştirilmiş: güncel hali yüklenir.
      await showConflictDialog(context, error.message);
      await reload();
    } else {
      showMessage(context, error.message);
    }
    return;
  }
  if (!_undoable.contains(current) || !_undoable.contains(target)) {
    showSuccessMessage(context, 'Kaydedildi');
    return;
  }
  // "Geri al" ikinci bir istektir; kullanıcı o sırada ekrandan çıkmış olabilir.
  final messenger = ScaffoldMessenger.of(context);
  showUndoMessage(
    context,
    'Kaydedildi',
    onUndo: () async {
      final undoError = await change(current);
      if (undoError?.type == AppErrorType.sessionExpired) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(undoError?.message ?? 'Geri alındı')),
        );
      if (undoError != null) await reload();
    },
  );
}
