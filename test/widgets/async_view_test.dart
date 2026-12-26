import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/view_status.dart';
import 'package:itops_mobile/widgets/async_view.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

AsyncView _view(
  ViewStatus status, {
  AppException? error,
  VoidCallback? onRetry,
}) => AsyncView(
  status: status,
  error: error,
  onRetry: onRetry,
  emptyMessage: 'Henüz talebiniz yok',
  builder: (_) => const Text('VERİ'),
);

void main() {
  testWidgets('loading: yalnızca iskelet', (tester) async {
    await tester.pumpWidget(_wrap(_view(ViewStatus.loading)));
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('VERİ'), findsNothing);
  });

  testWidgets('data: içerik gösterilir', (tester) async {
    await tester.pumpWidget(_wrap(_view(ViewStatus.data)));
    expect(find.text('VERİ'), findsOneWidget);
  });

  testWidgets('empty: açıklama mesajı gösterilir', (tester) async {
    await tester.pumpWidget(_wrap(_view(ViewStatus.empty)));
    expect(find.text('Henüz talebiniz yok'), findsOneWidget);
    expect(find.text('VERİ'), findsNothing);
  });

  testWidgets('error: Türkçe mesaj ve "Tekrar dene" onRetry\'ı çağırır', (
    tester,
  ) async {
    var retried = 0;
    await tester.pumpWidget(
      _wrap(
        _view(
          ViewStatus.error,
          error: const AppException.network(),
          onRetry: () => retried++,
        ),
      ),
    );
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    expect(retried, 1);
  });

  testWidgets('error: onRetry yoksa düğme gösterilmez', (tester) async {
    await tester.pumpWidget(
      _wrap(_view(ViewStatus.error, error: const AppException.server())),
    );
    expect(find.text(AppErrorMessages.server), findsOneWidget);
    expect(find.text('Tekrar dene'), findsNothing);
  });

  testWidgets('360 dp ve %130 yazı büyütmede taşma olmaz (NFR-05)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: _wrap(
          _view(
            ViewStatus.error,
            error: const AppException.network(),
            onRetry: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
