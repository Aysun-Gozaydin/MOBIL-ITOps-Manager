import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/widgets/titleless_page.dart';

/// Açık sayfanın adı: başlık çubuğunda ya da başlıksız sayfada ekran okuyucu için yazar.
Finder pageTitle(String name) => find.byWidgetPredicate((widget) {
  if (widget is TitlelessPage) return widget.name == name;
  final title = widget is AppBar ? widget.title : null;
  return title is Text && title.data == name;
}, description: '"$name" sayfası');

/// Ekranı verilen boyuta ve yazı ölçeğine getirir; test bitince eski haline döner.
void setScreen(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// T16: telefon, yatay telefon ve tablet.
const checkedSizes = [Size(360, 640), Size(640, 360), Size(800, 1000)];
