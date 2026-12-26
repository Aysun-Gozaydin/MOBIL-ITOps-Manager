import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../providers/ticket_detail_provider.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';

/// Talep işleminin hatası (docs/modules/tickets.md "Sunucudan gelen hatalar").
/// Talep bu sırada değişmiş ya da istek sunucuya ulaşmış olabilir; bu yüzden hep yenilenir.
Future<void> showTicketError(BuildContext context, AppException error) async {
  if (error.type == AppErrorType.sessionExpired) return;
  final provider = context.read<TicketDetailProvider>();
  if (error.type == AppErrorType.conflict) {
    await showConflictDialog(context, error.message);
  } else {
    showMessage(context, error.message);
  }
  await provider.refresh();
}
