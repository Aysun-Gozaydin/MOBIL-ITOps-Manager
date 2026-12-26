import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

import '../golden/golden_support.dart';

/// Satır kırılması yazı tipinin genişliğine bağlıdır; bu dosya gerçek Inter'i yükler.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('uzun ad dar ekranda iki satıra iner, kesilmez', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppListRow(
            leading: const SizedBox.square(dimension: AppSizes.badge),
            title: 'Cisco Catalyst 9200 Anahtar',
            trailing: const StatusChip(
              label: 'Bakımda',
              tone: StatusTone.warning,
            ),
            onTap: () {},
          ),
        ),
      ),
    );
    final title = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text('Cisco Catalyst 9200 Anahtar'),
        matching: find.byType(RichText),
      ),
    );
    expect(title.didExceedMaxLines, isFalse);
    expect(title.size.height, 48);
  });
}
