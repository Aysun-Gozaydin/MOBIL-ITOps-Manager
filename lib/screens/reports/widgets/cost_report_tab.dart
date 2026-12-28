import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_menu.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../models/reports.dart';
import '../../../widgets/charts/bar_rows.dart';
import 'report_kpis.dart';
import 'report_tab.dart';

/// "Maliyet" sekmesi (Ç8, Ç9, FR-47). Yalnızca `reportCosts` yetkisi olan rolde kurulur; diğer
/// rollerde istek hiç gitmez (iş kuralı 1).
class CostReportTab extends StatelessWidget {
  const CostReportTab({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.chartColors;
    return ReportTab<CostReport>(
      fetch: (repository) => repository.fetchCosts(),
      isEmpty: (report) => report.categories.isEmpty,
      kpis: (report) => [
        ReportKpi.money(
          icon: AppIcons.build,
          title: 'Bakım maliyeti',
          amount: report.totalMaintenanceCost,
        ),
        ReportKpi.money(
          icon: AppIcons.receiptLong,
          title: 'Satın alma değeri',
          amount: report.totalPurchaseValue,
        ),
      ],
      cards: (context, report) => [
        ChartCard(
          title: 'Kategoriye göre bakım maliyeti',
          isEmpty: report.totalMaintenanceCost == 0,
          notes: const [
            'Tamamlanmış, garanti dışı bakımlar ve ücretli servis kayıtları. '
                'Emekli cihazlar dahil.',
          ],
          chart: BarRows(
            rows: [
              for (final c in report.categories)
                BarRow(
                  label: c.name,
                  value: formatMoney(c.maintenanceCost),
                  semanticLabel: '${c.name}, ${formatMoney(c.maintenanceCost)}',
                  parts: [(value: c.maintenanceCost, color: colors.first)],
                ),
            ],
          ),
        ),
        ChartCard(
          title: 'En çok bakım maliyeti olan 10 cihaz',
          isEmpty: report.topAssets.isEmpty,
          notes: const ['Cihaz detayı için satıra dokunun.'],
          chart: BarRows(
            rows: [
              for (final asset in report.topAssets)
                BarRow(
                  label: asset.tag,
                  value: formatMoney(asset.cost),
                  detail: asset.name,
                  semanticLabel:
                      '${asset.tag}, ${asset.name}, ${formatMoney(asset.cost)}',
                  parts: [(value: asset.cost, color: colors.first)],
                  onTap: () => context.push(
                    '${AppSection.assets.route}/${asset.assetId}',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
