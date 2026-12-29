import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/audit_text.dart';
import '../../../core/formatters.dart';
import '../../../models/audit_entry.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/info_row.dart';

/// Kaydın ayrıntısı (FR-61). İstek atmaz: değerler listeyle gelmiştir.
Future<void> showAuditDetail(BuildContext context, AuditEntry entry) =>
    showAppSheet<void>(
      context: context,
      title: auditActionLabel(entry),
      builder: (_) => _AuditDetail(entry: entry),
    );

class _AuditDetail extends StatefulWidget {
  const _AuditDetail({required this.entry});

  final AuditEntry entry;

  @override
  State<_AuditDetail> createState() => _AuditDetailState();
}

class _AuditDetailState extends State<_AuditDetail> {
  bool _showsUnchanged = false;

  static Widget _change(AuditChange change) => InfoRow(
    label: change.label,
    value: switch ((change.before, change.after)) {
      (final before?, final after?) when before != after => '$before → $after',
      (final before, final after) => after ?? before ?? '',
    },
  );

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final (:changed, :unchanged) = auditChanges(entry);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        InfoRow(label: 'Kayıt', value: auditRecordLabel(entry)),
        InfoRow(label: 'İşlemi yapan', value: auditActorLabel(entry)),
        InfoRow(label: 'Zaman', value: formatDateTime(entry.createdAt)),
        const Divider(),
        if (changed.isEmpty && unchanged.isEmpty)
          const Text('Bu işlemde değer kaydedilmez.'),
        ...changed.map(_change),
        if (_showsUnchanged)
          ...unchanged.map(_change)
        else if (unchanged.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              // Yazısı üstteki satırlarla aynı hizada başlasın.
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => _showsUnchanged = true),
              child: Text('Değişmeyen ${unchanged.length} alanı göster'),
            ),
          ),
      ],
    );
  }
}
