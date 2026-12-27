import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_router.dart';
import '../../../core/permissions.dart';
import '../../../models/assignment.dart';
import '../../../models/user.dart';
import '../../../providers/assignment_detail_provider.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import 'assignment_form_mode.dart';

/// Hangi zimmette ne yapılabileceği docs/modules/assignments.md "İşlem çubuğu" tablosundadır.
enum _Action {
  acknowledge('Teslim aldım', AppIcons.checkCircle),
  giveBack('İade al', AppIcons.assignmentReturn),
  transfer('Devret', AppIcons.swapHoriz);

  const _Action(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Zimmet detayının sabit çubuğu: teslim onayı, iade ve devir (FR-25, FR-26, FR-27).
class AssignmentActionBar extends StatelessWidget {
  const AssignmentActionBar({
    super.key,
    required this.assignment,
    required this.user,
  });

  final Assignment assignment;
  final User user;

  /// Yönetim rolünde çubuk her zaman vardır: işlem yoksa nedeni yazar.
  static bool isShownFor(User user, Assignment assignment) =>
      can(user.role, AppAction.assignmentReturn) ||
      canAcknowledge(user, assignment);

  Future<void> _run(BuildContext context, _Action action) => switch (action) {
    _Action.acknowledge => _acknowledge(context),
    _Action.giveBack => _openForm(
      context,
      AppRoutes.assignmentReturn(assignment.id),
    ),
    _Action.transfer => _openForm(
      context,
      AppRoutes.assignmentTransfer(assignment.id),
    ),
  };

  Future<void> _acknowledge(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cihazı teslim aldınız mı?',
      message:
          '${assignment.assetName} (${assignment.assetTag}) cihazını '
          'aldığınızı onaylıyorsunuz. Onay geri alınamaz.',
      confirmLabel: _Action.acknowledge.label,
    );
    if (!confirmed || !context.mounted) return;
    final provider = context.read<AssignmentDetailProvider>();
    final error = await provider.acknowledge();
    if (!context.mounted) return;
    if (error == null) {
      showSuccessMessage(context, 'Teslim onaylandı');
      return;
    }
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error.type == AppErrorType.sessionExpired) return;
    if (error.type == AppErrorType.conflict) {
      await showConflictDialog(context, error.message);
    } else {
      showMessage(context, error.message);
    }
    // Zimmet bu sırada kapanmış ya da onay sunucuya ulaşmış olabilir.
    await provider.refresh();
  }

  Future<void> _openForm(BuildContext context, String route) async {
    final provider = context.read<AssignmentDetailProvider>();
    final result = await context.push<AssignmentFormResult>(route);
    if (result == null || !context.mounted) return;
    final saved = result.assignment;
    if (saved == null) {
      await provider.refresh();
    } else if (saved.id == assignment.id) {
      provider.show(saved);
    } else {
      // Devirde yeni bir zimmet oluşur; kapanan kaydın yerine o açılır (iş kuralı 1).
      context.pushReplacement(
        AppRoutes.assignment(saved.id),
        extra: saved.state.name,
      );
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final actions = [
      if (canAcknowledge(user, assignment)) _Action.acknowledge,
      if (canReturn(user.role, assignment)) _Action.giveBack,
      if (canTransfer(user.role, assignment)) _Action.transfer,
    ];
    if (actions.isEmpty) {
      return ActionBar(
        primary: Text(
          'Kapanan zimmet değiştirilemez',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final isBusy = context.select<AssignmentDetailProvider, bool>(
      (provider) => provider.isAcknowledging,
    );
    final primary = actions.first;
    final others = actions.sublist(1);
    return ActionBar(
      primary: FilledButton.icon(
        onPressed: isBusy ? null : () => _run(context, primary),
        icon: Icon(primary.icon),
        label: Text(primary.label),
      ),
      secondary: others.isEmpty
          ? null
          : primary == _Action.acknowledge
          ? OutlinedButton(
              onPressed: isBusy ? null : () => _openOthers(context, others),
              child: const Text('İşlemler'),
            )
          : OutlinedButton.icon(
              onPressed: () => _run(context, others.single),
              icon: Icon(others.single.icon),
              label: Text(others.single.label),
            ),
    );
  }
}
