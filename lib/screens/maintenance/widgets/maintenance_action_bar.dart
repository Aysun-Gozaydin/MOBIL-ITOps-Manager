import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_router.dart';
import '../../../core/maintenance_rules.dart';
import '../../../models/enums.dart';
import '../../../models/maintenance.dart';
import '../../../providers/maintenance_detail_provider.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import 'maintenance_complete_dialog.dart';

/// Kapanan kaydın değişmeyeceği; işlem çubuğunda ve düzenleme formunda yazar.
const maintenanceClosedMessage = 'Kapanan bakım kaydı değiştirilemez';

enum _Action {
  start('Başlat', AppIcons.autorenew),
  resume('Devam et', AppIcons.autorenew),
  hold('Beklemeye al', AppIcons.hourglassTop),
  complete('Tamamla', AppIcons.checkCircle),
  edit('Düzenle', AppIcons.edit),
  cancel('İptal et', AppIcons.doNotDisturbOn);

  const _Action(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Bakımın işlem çubuğu (FR-39, FR-40). Hangi durumda ne yapılabileceği `maintenance_rules.dart`
/// dosyasındadır; kapanan kayıtta işlem yoktur.
class MaintenanceActionBar extends StatelessWidget {
  const MaintenanceActionBar({
    super.key,
    required this.item,
    required this.role,
  });

  final MaintenanceItem item;
  final UserRole role;

  _Action _actionOf(MaintenanceStatus target) => switch (target) {
    MaintenanceStatus.inProgress
        when item.status == MaintenanceStatus.waiting =>
      _Action.resume,
    MaintenanceStatus.inProgress => _Action.start,
    MaintenanceStatus.waiting => _Action.hold,
    MaintenanceStatus.completed => _Action.complete,
    MaintenanceStatus.cancelled => _Action.cancel,
    // Hiçbir durumdan "Planlandı"ya dönülmez.
    MaintenanceStatus.planned => throw StateError('$target'),
  };

  Future<void> _openOthers(BuildContext context, List<_Action> others) async {
    final action = await showAppSheet<_Action>(
      context: context,
      title: 'İşlemler',
      builder: (context) => Column(
        children: [
          for (final action in others)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(action.icon),
              title: Text(action.label),
              onTap: () => Navigator.pop(context, action),
            ),
        ],
      ),
    );
    if (action != null && context.mounted) await _run(context, action);
  }

  Future<void> _run(BuildContext context, _Action action) async {
    switch (action) {
      case _Action.start:
        final confirmed = await showConfirmDialog(
          context,
          title: 'Bakım başlatılsın mı?',
          message:
              '${item.assetTag} cihazı "Bakımda" olur. Cihaz birine '
              'zimmetliyse zimmet sürer.',
          confirmLabel: action.label,
        );
        if (!confirmed || !context.mounted) return;
        await _change(
          context,
          MaintenanceStatus.inProgress,
          'Bakım başlatıldı',
        );
      case _Action.resume:
        await _change(
          context,
          MaintenanceStatus.inProgress,
          'Bakıma devam ediliyor',
        );
      case _Action.hold:
        await _change(
          context,
          MaintenanceStatus.waiting,
          'Bakım beklemeye alındı',
        );
      case _Action.complete:
        final choice = await showMaintenanceCompleteDialog(context, item);
        if (choice == null || !context.mounted) return;
        if (choice == CompleteChoice.editFirst) return _edit(context);
        await _change(context, MaintenanceStatus.completed, 'Bakım tamamlandı');
      case _Action.cancel:
        final confirmed = await showConfirmDialog(
          context,
          title: 'Bakım iptal edilsin mi?',
          message: [
            'İptal edilen kayıt yeniden açılamaz.',
            // Önceki "Arızalı" durumunu backend saklamaz (iş kuralı 3).
            if (item.status != MaintenanceStatus.planned)
              'Cihaz bakımdan çıkar ve kullanılabilir görünür. Arızası '
                  'sürüyorsa durumunu cihaz detayından "Arızalı" yapın.',
          ].join('\n\n'),
          confirmLabel: action.label,
          isDestructive: true,
        );
        if (!confirmed || !context.mounted) return;
        await _change(
          context,
          MaintenanceStatus.cancelled,
          'Bakım iptal edildi',
        );
      case _Action.edit:
        await _edit(context);
    }
  }

  Future<void> _change(
    BuildContext context,
    MaintenanceStatus status,
    String message,
  ) async {
    final provider = context.read<MaintenanceDetailProvider>();
    final error = await provider.changeStatus(status);
    if (!context.mounted) return;
    if (error == null) return showSuccessMessage(context, message);
    if (error.type == AppErrorType.sessionExpired) return;
    if (error.type == AppErrorType.conflict) {
      await showConflictDialog(context, error.message);
    } else {
      showMessage(context, error.message);
    }
    // Kayıt bu sırada değişmiş ya da istek sunucuya ulaşmış olabilir.
    await provider.refresh();
  }

  /// Kaydedilen değişikliği detay kendisi duyar; kayıt bu sırada kapanmışsa form true döner.
  Future<void> _edit(BuildContext context) async {
    final provider = context.read<MaintenanceDetailProvider>();
    final isOutdated = await context.push<bool>(
      AppRoutes.maintenanceEdit(item.id),
    );
    if (isOutdated ?? false) await provider.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final next = nextMaintenanceStatuses(role, item.status);
    if (next.isEmpty) {
      return ActionBar(
        primary: Text(
          maintenanceClosedMessage,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final primary = _actionOf(next.first);
    final others = [
      for (final status in next.skip(1))
        if (status != MaintenanceStatus.cancelled) _actionOf(status),
      if (canUpdateMaintenance(role, item.status)) _Action.edit,
      if (next.contains(MaintenanceStatus.cancelled)) _Action.cancel,
    ];
    final isBusy = context.select<MaintenanceDetailProvider, bool>(
      (provider) => provider.isChanging,
    );
    return ActionBar(
      secondary: OutlinedButton(
        onPressed: isBusy ? null : () => _openOthers(context, others),
        child: const Text('İşlemler'),
      ),
      primary: FilledButton.icon(
        onPressed: isBusy ? null : () => _run(context, primary),
        icon: Icon(primary.icon),
        label: Text(primary.label),
      ),
    );
  }
}
