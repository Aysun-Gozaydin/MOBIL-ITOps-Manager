import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../providers/report_provider.dart';
import '../../../repositories/report_repository.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/async_view.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/skeleton.dart';
import 'report_kpis.dart';

/// Raporlar ekranının bir sekmesi: verisini kendisi yükler ve yeniler. Sekme değişince durumu
/// korunur, yeniden istek atılmaz (K17).
class ReportTab<T> extends StatefulWidget {
  const ReportTab({
    super.key,
    required this.fetch,
    required this.isEmpty,
    required this.kpis,
    required this.cards,
  });

  final Future<T> Function(ReportRepository repository) fetch;
  final bool Function(T report) isEmpty;

  /// Grafiklerin üstündeki özet kutuları; değerleri aynı cevaptan gelir.
  final List<ReportKpi> Function(T report) kpis;
  final List<Widget> Function(BuildContext context, T report) cards;

  @override
  State<ReportTab<T>> createState() => _ReportTabState<T>();
}

class _ReportTabState<T> extends State<ReportTab<T>>
    with AutomaticKeepAliveClientMixin {
  late final ReportProvider<T> _provider;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final repository = context.read<ReportRepository>();
    _provider = ReportProvider(
      fetch: () => widget.fetch(repository),
      isEmpty: widget.isEmpty,
    )..load();
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final error = await _provider.refresh();
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (mounted) showMessage(context, error.message);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: _provider,
      builder: (context, _) => AsyncView(
        status: _provider.status,
        error: _provider.error,
        onRetry: _provider.load,
        loading: const _ReportSkeleton(),
        emptyIcon: AppIcons.barChart,
        emptyMessage: 'Gösterilecek veri yok',
        emptyHint: 'Kayıtlar eklendikçe grafikler burada oluşur.',
        emptyAction: FilledButton.tonalIcon(
          onPressed: _provider.load,
          icon: const Icon(AppIcons.refresh),
          label: const Text('Yenile'),
        ),
        builder: (context) => _content(context, _provider.report as T),
      ),
    );
  }

  Widget _content(BuildContext context, T report) => AppRefresh(
    module: AppModule.reports,
    onRefresh: _refresh,
    child: SingleChildScrollView(
      // İçerik ekrana sığsa da aşağı çekilebilsin.
      physics: const AlwaysScrollableScrollPhysics(),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(AppSizes.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.lg,
          children: [
            ReportKpiRow(children: widget.kpis(report)),
            _Columns(cards: widget.cards(context, report)),
          ],
        ),
      ),
    ),
  );
}

/// Kartlar telefonda alt alta, geniş ekranda iki sütunda (docs/05).
class _Columns extends StatelessWidget {
  const _Columns({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    Widget column(Iterable<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.lg,
      children: [...children],
    );
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return column(cards);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        for (final side in [0, 1])
          Expanded(
            child: column([
              for (final (index, card) in cards.indexed)
                if (index % 2 == side) card,
            ]),
          ),
      ],
    );
  }
}

/// Grafik kartı: başlık, kapsam notu, grafik. Bütün değerler 0 ise bunu yazar.
class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    required this.isEmpty,
    required this.chart,
    this.notes = const [],
    this.footer,
  });

  final String title;
  final bool isEmpty;
  final Widget chart;

  /// Grafiğin neyi saydığı; altında yazar (iş kuralı 3).
  final List<String> notes;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SectionCard(
      title: title,
      module: AppModule.reports,
      footer: isEmpty ? null : footer,
      children: [
        if (isEmpty)
          Text('Gösterilecek veri yok', style: theme.textTheme.bodyMedium)
        else
          chart,
        for (final note in notes) Text(note, style: muted),
      ],
    );
  }
}

/// Özet kutularının ve iki grafik kartının yeri.
class _ReportSkeleton extends StatelessWidget {
  const _ReportSkeleton();

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(AppSizes.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.lg,
        children: [
          ReportKpiRow(
            children: [_KpiSkeleton(), _KpiSkeleton(), _KpiSkeleton()],
          ),
          _CardSkeleton(),
          _CardSkeleton(),
        ],
      ),
    ),
  );
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Padding(
      padding: EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.lg,
        children: [
          SkeletonBox(widthFactor: 0.4),
          SkeletonBox(widthFactor: 1),
          SkeletonBox(widthFactor: 0.8),
          SkeletonBox(widthFactor: 0.6),
          SkeletonBox(widthFactor: 0.3),
        ],
      ),
    ),
  );
}

class _KpiSkeleton extends StatelessWidget {
  const _KpiSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Padding(
      padding: EdgeInsets.all(AppSizes.sm + AppSizes.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.sm,
        children: [
          SkeletonBox.badge(),
          SkeletonBox(widthFactor: 0.6),
          SkeletonBox(widthFactor: 0.8),
        ],
      ),
    ),
  );
}
