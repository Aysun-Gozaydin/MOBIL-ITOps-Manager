import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../models/enums.dart';
import '../../../models/reports.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/charts/bar_rows.dart';
import '../../../widgets/charts/chart_legend.dart';
import '../../../widgets/charts/month_columns.dart';
import '../../../widgets/status_chip.dart';
import 'report_kpis.dart';
import 'report_tab.dart';

/// "Talepler" sekmesi: altı aylık gidiş ve kategoriler (Ç4, Ç5, FR-46).
class TicketReportTab extends StatelessWidget {
  const TicketReportTab({super.key});

  @override
  Widget build(BuildContext context) => ReportTab<TicketReport>(
    fetch: (repository) => repository.fetchTickets(),
    isEmpty: (report) => report.total == 0,
    kpis: (report) => [
      ReportKpi(
        icon: AppIcons.confirmationNumber,
        title: 'Toplam talep',
        count: report.total,
      ),
      ReportKpi(
        icon: AppIcons.inbox,
        title: 'Açık talep',
        count: report.open,
        tone: StatusChip.ticketToneOf(TicketStatus.open),
      ),
    ],
    cards: (context, report) => [
      _TrendCard(trend: report.trend),
      _categories(context, report),
    ],
  );

  Widget _categories(BuildContext context, TicketReport report) {
    final colors = context.chartColors;
    String detail(CategoryTickets c, String separator) => [
      '${c.open} açık',
      '${c.resolved} çözülen',
      if (c.averageHours != null)
        'ortalama ${formatNumber(c.averageHours!)} saat',
    ].join(separator);

    return ChartCard(
      title: 'Kategoriye göre talepler',
      isEmpty: report.total == 0,
      notes: const [
        'Çözülen, kapatılan talepleri de sayar. Süre, çözüm süresidir.',
      ],
      chart: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          ChartLegend(
            series: [
              (name: 'Açık', color: colors.first),
              (name: 'Çözülen', color: colors.second),
            ],
          ),
          BarRows(
            rows: [
              for (final c in report.categories)
                BarRow(
                  label: c.category.label,
                  value: '${c.total}',
                  detail: detail(c, ' · '),
                  semanticLabel:
                      '${c.category.label}, ${c.total} talep, ${detail(c, ', ')}',
                  parts: [
                    (value: c.open, color: colors.first),
                    (value: c.resolved, color: colors.second),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Son altı ay; grafik ya da aynı sayıların tablosu.
class _TrendCard extends StatefulWidget {
  const _TrendCard({required this.trend});

  final List<MonthlyTickets> trend;

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  bool _showsTable = false;

  @override
  Widget build(BuildContext context) => ChartCard(
    title: 'Son 6 ayda talepler',
    isEmpty: widget.trend.every((m) => m.opened == 0 && m.resolved == 0),
    chart: _showsTable ? _table(context) : _columns(context),
    footer: CardAction(
      label: _showsTable ? 'Grafik olarak göster' : 'Tablo olarak göster',
      icon: AppIcons.chevronRight,
      onPressed: () => setState(() => _showsTable = !_showsTable),
    ),
  );

  Widget _columns(BuildContext context) {
    final colors = context.chartColors;
    return MonthColumns(
      series: [
        (name: 'Açılan', color: colors.first),
        (name: 'Çözülen', color: colors.second),
      ],
      months: [
        for (final m in widget.trend)
          (
            label: formatShortMonth(m.month),
            // Son satır sunucunun içinde bulunduğu aydır.
            note: m == widget.trend.last ? '(sürüyor)' : null,
            description:
                '${formatMonth(m.month)}: ${m.opened} açılan, ${m.resolved} çözülen',
            first: m.opened,
            second: m.resolved,
          ),
      ],
    );
  }

  Widget _table(BuildContext context) {
    final text = Theme.of(context).textTheme;
    TableRow row(String month, String opened, String resolved, TextStyle? s) =>
        TableRow(
          children: [
            for (final (index, cell) in [month, opened, resolved].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
                child: Text(
                  cell,
                  textAlign: index == 0 ? TextAlign.start : TextAlign.end,
                  style: s,
                ),
              ),
          ],
        );
    return Table(
      columnWidths: const {0: FlexColumnWidth(2)},
      children: [
        row('Ay', 'Açılan', 'Çözülen', text.labelLarge),
        for (final m in widget.trend)
          row(
            '${formatMonth(m.month)}${m == widget.trend.last ? ' (sürüyor)' : ''}',
            '${m.opened}',
            '${m.resolved}',
            text.bodyMedium,
          ),
      ],
    );
  }
}
