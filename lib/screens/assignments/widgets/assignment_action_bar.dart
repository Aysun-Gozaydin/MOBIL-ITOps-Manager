import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../models/assignment.dart';
import '../../../providers/assignment_detail_provider.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';

/// Zimmet detayının sabit çubuğu: cihazı alan kişinin teslim onayı (FR-25).
class AssignmentActionBar extends StatelessWidget {
  const AssignmentActionBar({super.key, required this.assignment});

  final Assignment assignment;

  Future<void> _acknowledge(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cihazı teslim aldınız mı?',
      message:
          '${assignment.assetName} (${assignment.assetTag}) cihazını '
          'aldığınızı onaylıyorsunuz. Onay geri alınamaz.',
      confirmLabel: 'Teslim aldım',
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

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<AssignmentDetailProvider, bool>(
      (provider) => provider.isAcknowledging,
    );
    return ActionBar(
      primary: FilledButton.icon(
        onPressed: isBusy ? null : () => _acknowledge(context),
        icon: const Icon(AppIcons.checkCircle),
        label: const Text('Teslim aldım'),
      ),
    );
  }
}
