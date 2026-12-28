import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/providers/paged_list_provider.dart';
import 'package:itops_mobile/widgets/paged_list_view.dart';

/// Cevapları testin verdiği liste.
class _Numbers extends PagedListProvider<int> {
  _Numbers() : super(changes: ChangeNotifier());

  final List<(Object?, Completer<ListSlice<int>>)> calls = [];

  @override
  bool get isFiltered => false;

  @override
  int idOf(int item) => item;

  @override
  Future<ListSlice<int>> fetchSlice(Object? cursor) {
    final answer = Completer<ListSlice<int>>();
    calls.add((cursor, answer));
    return answer.future;
  }

  void answerFirstPage() =>
      calls.last.$2.complete((items: [1, 2], total: 4, next: 1));
}

/// Sonraki sayfa beklenirken liste yenilenirse gösterge dönüp kalmaz (NFR-09).
void main() {
  Future<_Numbers> open(WidgetTester tester) async {
    final numbers = _Numbers();
    addTearDown(numbers.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: numbers,
            builder: (context, _) => PagedListView<int>(
              list: numbers,
              module: AppModule.general,
              scrollController: scroll,
              empty: const EmptyListInfo(
                icon: AppIcons.info,
                message: 'Boş',
                hint: '',
              ),
              itemBuilder: (item) => Text('Satır $item'),
            ),
          ),
        ),
      ),
    );
    unawaited(numbers.load());
    numbers.answerFirstPage();
    await tester.pump();
    await tester.pump();
    // Liste kısa: sonraki sayfa hemen istendi, cevabı bekleniyor.
    expect(numbers.calls.last.$1, 1);
    return numbers;
  }

  testWidgets('yenileme başarılıysa sonraki sayfa yeniden istenir', (
    tester,
  ) async {
    final numbers = await open(tester);
    unawaited(numbers.refresh());
    numbers.answerFirstPage();
    await tester.pump();
    await tester.pump();
    expect(numbers.calls.map((c) => c.$1), [null, 1, null, 1]);
    numbers.calls.last.$2.complete((items: [3, 4], total: 4, next: null));
    await tester.pumpAndSettle();
    expect(find.text('Satır 4'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('yenileme başarısızsa altta hata çıkar, "Tekrar dene" sürdürür', (
    tester,
  ) async {
    final numbers = await open(tester);
    unawaited(numbers.refresh());
    numbers.calls.last.$2.completeError(const AppException.network());
    await tester.pumpAndSettle();
    expect(find.text('Satır 2'), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(numbers.calls.last.$1, 1);
    numbers.calls.last.$2.complete((items: [3, 4], total: 4, next: null));
    await tester.pumpAndSettle();
    expect(find.text('Satır 4'), findsOneWidget);
  });

  testWidgets('yatayda çentik payı süzgeci, toplamı ve satırları birlikte '
      'kaydırır (NFR-05)', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1000, 450)
      ..padding = const FakeViewPadding(left: 60);
    addTearDown(tester.view.reset);
    final numbers = _Numbers();
    addTearDown(numbers.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    unawaited(numbers.load());
    numbers.calls.single.$2.complete((items: [1], total: 1, next: null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: numbers,
            builder: (context, _) => PagedListView<int>(
              list: numbers,
              module: AppModule.general,
              scrollController: scroll,
              empty: const EmptyListInfo(
                icon: AppIcons.info,
                message: 'Boş',
                hint: '',
              ),
              filterBar: const SizedBox(
                key: Key('süzgeç'),
                width: double.infinity,
                height: 40,
              ),
              totalText: '1 kayıt',
              itemBuilder: (item) => SizedBox(
                key: Key('satır $item'),
                width: double.infinity,
                height: 40,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Çentik payı yalnızca satırlara verilirse süzgeç sola kayık durur.
    final row = tester.getRect(find.byKey(const Key('satır 1')));
    final filter = tester.getRect(find.byKey(const Key('süzgeç')));
    expect(filter.left, row.left);
    expect(filter.right, row.right);
    expect(
      tester.getTopLeft(find.text('1 kayıt')).dx,
      row.left + AppSizes.screenPadding,
    );
  });
}
