import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../models/enums.dart';
import '../../../models/reports.dart';
import '../../../widgets/charts/bar_rows.dart';
import '../../../widgets/status_chip.dart';
import 'report_kpis.dart';
import 'report_tab.dart';

/// "Bakım" sekmesi: açık bakımlar ve periyodik bakım ihtiyacı (Ç6, Ç7, FR-46).
class MaintenanceReportTab extends StatelessWidget {
  const MaintenanceReportTab({super.key});

  @override
  Widget build(BuildContext context) => ReportTab<MaintenanceReport>(
    fetch: (repository) => repository.fetchMaintenance(),
    isEmpty: (report) => report.openCount == 0 && _dueTotal(report) == 0,
    kpis: (report) => [
      ReportKpi(
        icon: AppIcons.eventBusy,
        title: 'Geciken',
        count: report.overdue,
        note: 'Tarihi geçmiş plan',
        tone: StatusChip.maintenanceToneOf(
          MaintenanceStatus.planned,
          isOverdue: true,
        ),
        isAlert: true,
      ),
      ReportKpi(
        icon: AppIcons.event,
        title: 'Yaklaşan',
        count: report.upcoming,
        note: '30 gün içinde',
        tone: StatusChip.maintenanceToneOf(MaintenanceStatus.planned),
      ),
    ],
    cards: (context, report) => [_open(context, report), _due(context, report)],
  );

  static int _dueTotal(MaintenanceReport report) =>
      report.dueWithoutPlan + report.dueWithPlan + report.notDue;

  Widget _open(BuildContext context, MaintenanceReport report) {
    final tones = Theme.of(context).extension<StatusColors>()!;
    BarRow row(
      String label,
      int count,
      MaintenanceStatus status, {
      bool isOverdue = false,
    }) => BarRow(
      label: label,
      value: '$count',
      semanticLabel: '$label, $count bakım',
      parts: [
        (
          value: count,
          color: tones
              .of(StatusChip.maintenanceToneOf(status, isOverdue: isOverdue))
              .$2,
        ),
      ],
    );
    return ChartCard(
      title: 'Açık bakımlar',
      isEmpty: report.openCount == 0,
      notes: [
        'Geciken: planlanmış, tarihi geçmiş bakım.',
        if (report.isTruncated)
          'En eski ${MaintenanceReport.maxScheduleRows} açık bakıma göre.',
      ],
      chart: BarRows(
        rows: [
          row(
            'Geciken',
            report.overdue,
            MaintenanceStatus.planned,
            isOverdue: true,
          ),
          for (final (status, count) in [
            (MaintenanceStatus.planned, report.planned),
            (MaintenanceStatus.inProgress, report.inProgress),
            (MaintenanceStatus.waiting, report.waiting),
          ])
            row(status.label, count, status),
        ],
      ),
    );
  }

  Widget _due(BuildContext context, MaintenanceReport report) {
    final colors = context.chartColors;
    return ChartCard(
      title: 'Periyodik bakım ihtiyacı',
      isEmpty: _dueTotal(report) == 0,
      notes: const [
        'Süresi geçti: kategorisinin bakım aralığı dolmuş cihaz; planı '
            'olmayabilir. Emekli hariç.',
      ],
      chart: BarRows(
        rows: [
          for (final (label, count) in [
            ('Süresi geçti, planı yok', report.dueWithoutPlan),
            ('Süresi geçti, planlı', report.dueWithPlan),
            ('Süresi gelmedi', report.notDue),
          ])
            BarRow(
              label: label,
              value: '$count',
              semanticLabel: '$label, $count cihaz',
              parts: [(value: count, color: colors.first)],
            ),
        ],
      ),
    );
  }
}
