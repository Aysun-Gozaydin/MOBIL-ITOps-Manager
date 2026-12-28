import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/audit_text.dart';
import '../../../models/audit_entry.dart';
import '../../../providers/audit_list_provider.dart';
import '../../../widgets/date_field.dart';
import '../../../widgets/filter_menu.dart';

/// İşlem, kayıt türü ve tarih aralığı (FR-60).
class AuditFilterBar extends StatelessWidget {
  const AuditFilterBar({super.key, required this.onChanged});

  final ValueChanged<AuditFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AuditListProvider>();
    final (:action, :entityType, :from, :to) = list.filters;
    final dates = [
      DateField(
        // "Filtreleri temizle" alanın kendi değerini de sıfırlasın.
        key: ValueKey(('from', from)),
        label: 'Başlangıç',
        initialValue: from,
        onChanged: (date) => onChanged((
          action: action,
          entityType: entityType,
          from: date,
          to: to,
        )),
      ),
      DateField(
        key: ValueKey(('to', to)),
        label: 'Bitiş',
        initialValue: to,
        serverError: list.hasInvalidDates
            ? 'Bitiş tarihi başlangıçtan önce olamaz'
            : null,
        onChanged: (date) => onChanged((
          action: action,
          entityType: entityType,
          from: from,
          to: date,
        )),
      ),
    ];
    // Büyük yazıda tarih yarım genişliğe sığmaz.
    final isStacked =
        MediaQuery.textScalerOf(context).scale(1) > AppSizes.largeTextScale;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                name: 'İşlem',
                value: action,
                options: AuditAction.values,
                labelOf: (action) => action.label,
                onChanged: (value) => onChanged((
                  action: value,
                  entityType: entityType,
                  from: from,
                  to: to,
                )),
              ),
              if (list.entityTypes.isNotEmpty)
                FilterMenu(
                  name: 'Kayıt türü',
                  value: entityType,
                  options: list.entityTypes,
                  labelOf: auditEntityLabel,
                  onChanged: (value) => onChanged((
                    action: action,
                    entityType: value,
                    from: from,
                    to: to,
                  )),
                ),
            ],
          ),
          if (isStacked)
            ...dates
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.sm,
              children: [for (final date in dates) Expanded(child: date)],
            ),
        ],
      ),
    );
  }
}
