import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../models/enums.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/reports.dart';
import '../../../widgets/charts/bar_rows.dart';
import '../../../widgets/charts/chart_legend.dart';
import '../../../widgets/status_chip.dart';
import 'report_kpis.dart';
import 'report_tab.dart';

/// "Cihazlar" sekmesi: durum, kategori ve birim dağılımı (Ç1 - Ç3, FR-46).
class InventoryReportTab extends StatelessWidget {
  const InventoryReportTab({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.chartColors;
    return ReportTab<InventoryReport>(
      fetch: (repository) => repository.fetchInventory(),
      isEmpty: (report) => report.total == 0,
      kpis: (report) => [
        ReportKpi(
          icon: AppIcons.devices,
          title: 'Toplam',
          count: report.total,
          note: 'Emekli dahil',
        ),
        for (final (status, icon) in const [
          (AssetStatus.available, AppIcons.checkCircle),
          (AssetStatus.faulty, AppIcons.report),
        ])
          ReportKpi(
            icon: icon,
            title: status.label,
            count: report.countOf(status),
            tone: StatusChip.toneOf(status),
            isAlert: status == AssetStatus.faulty,
          ),
      ],
      cards: (context, report) => [
        _statuses(context, report),
        _categories(report, colors.first),
        _departments(report, colors),
      ],
    );
  }

  Widget _statuses(BuildContext context, InventoryReport report) {
    final tones = Theme.of(context).extension<StatusColors>()!;
    return ChartCard(
      title: 'Cihaz durumu',
      isEmpty: report.total == 0,
      notes: const ['Emekli cihazlar dahildir.'],
      chart: BarRows(
        rows: [
          for (final (:status, :count) in report.statuses)
            BarRow(
              label: status.label,
              value: '$count',
              semanticLabel: '${status.label}, $count cihaz',
              parts: [
                (value: count, color: tones.of(StatusChip.toneOf(status)).$2),
              ],
            ),
        ],
      ),
    );
  }

  Widget _categories(InventoryReport report, Color color) => ChartCard(
    title: 'Kategoriye göre cihaz',
    isEmpty: report.categories.every((c) => c.count == 0),
    notes: const ['Emekli hariç.'],
    chart: BarRows(
      rows: [
        for (final (:name, :count) in report.categories)
          BarRow(
            label: name,
            value: '$count',
            semanticLabel: '$name, $count cihaz',
            parts: [(value: count, color: color)],
          ),
      ],
    ),
  );

  Widget _departments(InventoryReport report, ChartColors colors) {
    return ChartCard(
      title: 'Birime göre cihaz',
      isEmpty: report.departments.isEmpty,
      notes: ['Zimmetli olmayan: ${report.unassigned} cihaz. Emekli hariç.'],
      chart: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          ChartLegend(
            series: [
              (name: 'Kişisel', color: colors.first),
              (name: 'Ortak', color: colors.second),
            ],
          ),
          BarRows(
            rows: [
              for (final (:name, :personal, :shared) in report.departments)
                BarRow(
                  label: name,
                  value: '${personal + shared}',
                  detail: '$personal kişisel · $shared ortak',
                  semanticLabel:
                      '$name, $personal kişisel, $shared ortak cihaz',
                  parts: [
                    (value: personal, color: colors.first),
                    (value: shared, color: colors.second),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
