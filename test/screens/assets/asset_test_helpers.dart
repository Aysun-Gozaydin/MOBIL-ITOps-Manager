import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/core/formatters.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

typedef Responses = Map<String, Future<ResponseBody> Function()>;

Future<ResponseBody> networkError() async => throw DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);

Future<ResponseBody> Function() ok(Object? body) =>
    () async => jsonResponse(body, 200);

Future<ResponseBody> Function() failure(int status, String message) =>
    () async => jsonResponse({'status': status, 'message': message}, status);

Future<ResponseBody> jsonResponseWithFields(
  Map<String, String> fieldErrors,
) async => jsonResponse({
  'status': 400,
  'message': 'Geçersiz istek',
  'fieldErrors': fieldErrors,
}, 400);

Finder title(String text) => pageTitle(text);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pullDown(WidgetTester tester, Finder finder) async {
  await tester.fling(finder, const Offset(0, 400), 1000);
  await tester.pumpAndSettle();
}

/// Uygulamayı [role] ile açar ve [location] adresine gider.
Future<AppHarness> openAt(
  WidgetTester tester,
  String role,
  String location, {
  Responses responses = const {},
  Size size = const Size(400, 800),
  double textScale = 1,
  bool settle = true,
}) async {
  await initializeFormatters();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final app = AppHarness(token: 't')..responses.addAll(responses);
  app.repo.onFetchMe = () async => sampleUser(role: role);
  await app.pump(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);
  if (settle) {
    await tester.pumpAndSettle();
    // Üstteki ekranın altında kalan ekran isteğini son karede başlatabilir; cevabı da beklenir.
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return app;
}
