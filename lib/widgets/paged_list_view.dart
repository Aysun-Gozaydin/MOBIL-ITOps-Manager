import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_exception.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../core/view_status.dart';
import '../providers/paged_list_provider.dart';
import 'app_illustration.dart';
import 'app_refresh.dart';
import 'async_view.dart';
import 'centered_content.dart';
import 'form_widgets.dart';
import 'offline_banner.dart';
import 'section_header.dart';
import 'skeleton.dart';

/// Listenin boş görünümü.
class EmptyListInfo {
  const EmptyListInfo({
    required this.icon,
    required this.message,
    required this.hint,
    this.illustration = IllustrationKind.empty,
    this.action,
  });

  final IconData icon;
  final String message;
  final String hint;
  final IllustrationKind illustration;
  final Widget? action;
}

/// Sayfalı listelerin ortak ekranı: filtreler, toplam, satırlar, sonraki sayfa ve dört durum.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.list,
    required this.module,
    required this.scrollController,
    required this.empty,
    required this.itemBuilder,
    this.filterBar,
    this.totalText,
    this.hasFab = false,
    this.sectionOf,
  });

  final PagedListProvider<T> list;
  final AppModule module;
  final ScrollController scrollController;
  final EmptyListInfo empty;
  final Widget Function(T item) itemBuilder;

  /// Listeyle birlikte kayar: yatay ekranda klavye açılınca taşma olmaz.
  final Widget? filterBar;
  final String? totalText;

  /// Satırlar yüzen düğmenin altında kalmasın. Tablette liste düğmenin üstünde biter: satırın sağındaki
  /// etiket düğmeyle aynı hizadadır, kaydırırken de örtülürdü. Telefonda (yatay dahil) yükseklik azdır,
  /// yalnızca listenin sonuna boşluk eklenir.
  final bool hasFab;

  /// Verilirse liste bölünür: bölümü değişen satırdan önce başlık, aynı bölümdeki satırlar arasında
  /// ince çizgi olur. Kayıtlar bölüme göre sıralı gelmelidir.
  final String Function(T item)? sectionOf;

  Future<void> _refresh(BuildContext context) async {
    final error = await list.refresh();
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  bool get _hasRows =>
      list.status == ViewStatus.data || list.status == ViewStatus.empty;

  /// İnternet yokken listenin tamamı elde olmayabilir; "245 cihaz" yazıp 20 satır göstermeyelim.
  String? get _totalText =>
      totalText != null && list.isOffline && list.items.length < list.total
      ? '${list.items.length} / ${list.total} kayıt gösteriliyor'
      : totalText;

  bool _endsAboveFab(BuildContext context) =>
      hasFab &&
      MediaQuery.sizeOf(context).shortestSide >= AppSizes.tabletBreakpoint;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (list.isOffline && _hasRows && list.updatedAt != null)
        OfflineBanner(
          updatedAt: list.updatedAt!,
          onRetry: () => _refresh(context),
        ),
      Expanded(
        child: _endsAboveFab(context)
            ? SafeArea(
                top: false,
                left: false,
                right: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.fabClearance),
                  child: _scroll(context),
                ),
              )
            : _scroll(context),
      ),
    ],
  );

  Widget _scroll(BuildContext context) => AppRefresh(
    module: module,
    onRefresh: () => _refresh(context),
    child: CustomScrollView(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (filterBar != null) _header(CenteredContent(child: filterBar!)),
        if (list.status == ViewStatus.data)
          ..._rows(context)
        else
          SliverFillRemaining(
            child: AsyncView(
              status: list.status,
              error: list.error,
              onRetry: list.load,
              loading: const SkeletonList(),
              emptyIcon: empty.icon,
              emptyIllustration: empty.illustration,
              emptyMessage: empty.message,
              emptyHint: empty.hint,
              emptyAction: empty.action,
              builder: (context) => const SizedBox.shrink(),
            ),
          ),
      ],
    ),
  );

  /// Yatayda kamera çentiğinin payı satırlarla aynı verilir; yoksa süzgeç satırlardan kayık durur.
  Widget _header(Widget child) => SliverSafeArea(
    top: false,
    bottom: false,
    sliver: SliverToBoxAdapter(child: child),
  );

  Widget _row(int index) {
    final item = list.items[index];
    final row = itemBuilder(item);
    if (sectionOf == null) return row;
    final section = sectionOf!(item);
    final startsSection =
        index == 0 || sectionOf!(list.items[index - 1]) != section;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (startsSection)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSizes.lg,
              AppSizes.screenPadding,
              AppSizes.sm,
            ),
            child: SectionHeader(title: section),
          )
        else
          const Divider(height: AppSizes.hairline),
        row,
      ],
    );
  }

  List<Widget> _rows(BuildContext context) => [
    if (_totalText != null)
      _header(
        CenteredContent(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenPadding,
              vertical: AppSizes.sm,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _totalText!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ),
      ),
    SliverSafeArea(
      top: false,
      // Düğme telefonun gezinme çubuğunun üstüne çıkar: pay o boşluğa eklenir, yerine geçmez.
      sliver: SliverPadding(
        padding: EdgeInsets.only(
          bottom: hasFab && !_endsAboveFab(context) ? AppSizes.fabClearance : 0,
        ),
        sliver: SliverList.builder(
          itemCount: list.items.length + (list.hasMore ? 1 : 0),
          itemBuilder: (context, index) => CenteredContent(
            child: index < list.items.length
                ? _row(index)
                : _NextPage(
                    // Her sayfadan ve yenilemeden sonra yeni bir satırdır, böylece sonraki sayfayı
                    // yeniden ister. Uzunluk yetmez: yenilenen liste aynı uzunlukta olabilir.
                    key: ObjectKey(list.items),
                    error: list.loadMoreError,
                    load: list.loadMore,
                  ),
          ),
        ),
      ),
    ),
  ];
}

/// Listenin son satırı: ekrana yaklaşınca sonraki sayfayı ister (NFR-09).
class _NextPage extends StatefulWidget {
  const _NextPage({super.key, required this.error, required this.load});

  final AppException? error;
  final Future<void> Function({bool retry}) load;

  @override
  State<_NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<_NextPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    return Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Center(
        child: error == null
            ? const CircularProgressIndicator()
            : Column(
                spacing: AppSizes.sm,
                children: [
                  Text(error.message, textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: () => widget.load(retry: true),
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
      ),
    );
  }
}
