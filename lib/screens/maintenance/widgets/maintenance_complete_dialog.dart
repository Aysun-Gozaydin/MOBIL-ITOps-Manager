import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../models/maintenance.dart';

enum CompleteChoice { editFirst, complete }

/// Tamamlama onayı (FR-39). Kapanan kayda maliyet ve parça eklenemediği için ikisini gösterir ve
/// önce düzenlemeyi de sunar (karar 2026-12-28). Vazgeçilirse null döner.
Future<CompleteChoice?> showMaintenanceCompleteDialog(
  BuildContext context,
  MaintenanceItem item,
) {
  final cost = item.cost;
  return showDialog<CompleteChoice>(
    context: context,
    builder: (context) => AlertDialog(
      constraints: const BoxConstraints(maxWidth: AppSizes.maxDialogWidth),
      scrollable: true,
      title: const Text('Bakım tamamlansın mı?'),
      content: Text(
        [
          if (cost == null)
            'Maliyet girilmedi, sonradan eklenemez.'
          else
            'Maliyet: ${formatMoney(cost)}'
                '${item.coveredByWarranty ? ' (garanti kapsamında)' : ''}',
          'Değişen parça: ${item.partsReplaced ?? 'Girilmedi'}',
          'Tamamlanan kayıt değiştirilemez.',
        ].join('\n\n'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, CompleteChoice.editFirst),
          child: const Text('Önce bilgileri gir'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, CompleteChoice.complete),
          child: const Text('Tamamla'),
        ),
      ],
    ),
  );
}
