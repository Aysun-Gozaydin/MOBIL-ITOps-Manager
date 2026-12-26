@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/widgets/app_illustration.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';
import 'package:itops_mobile/widgets/initials_avatar.dart';
import 'package:itops_mobile/widgets/module_badge.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/section_card.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/stat_card.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

import 'golden_support.dart';

const _icons = {
  AppModule.general: AppIcons.home,
  AppModule.assets: AppIcons.devices,
  AppModule.tickets: AppIcons.confirmationNumber,
  AppModule.assignments: AppIcons.assignmentInd,
  AppModule.maintenance: AppIcons.build,
  AppModule.reports: AppIcons.barChart,
  AppModule.management: AppIcons.group,
};

const _statuses = {
  'Müsait': StatusTone.positive,
  'Zimmetli': StatusTone.active,
  'Bakımda': StatusTone.warning,
  'Arızalı': StatusTone.danger,
  'Emekli': StatusTone.neutral,
};

const _rows = [
  (SpecType.computer, 'Lenovo ThinkPad T14', 'A-0004 · Dizüstü', 'Müsait'),
  (SpecType.network, 'Cisco Catalyst 9200', 'A-0011 · Ağ Cihazı', 'Bakımda'),
  (SpecType.monitor, 'Dell U2723QE', 'A-0018 · Monitör', 'Zimmetli'),
  (SpecType.printer, 'HP LaserJet M404', 'A-0021 · Yazıcı', 'Arızalı'),
];

/// G1: bütün ortak bileşenler bir arada. İçerik yalnızca testtedir.
class _Board extends StatelessWidget {
  const _Board();

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: ModuleFab(
      module: AppModule.assets,
      icon: AppIcons.add,
      label: 'Cihaz ekle',
      onPressed: () {},
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.lg,
        children: [
          const GradientHeader(
            title: 'Merhaba, Işıl',
            subtitle: 'BT personeli',
            leading: InitialsAvatar(name: 'Işıl İnce', onGradient: true),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final MapEntry(key: module, value: icon) in _icons.entries)
                ModuleBadge(module: module, icon: icon),
            ],
          ),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final MapEntry(key: label, value: tone) in _statuses.entries)
                StatusChip(label: label, tone: tone),
            ],
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.lg,
              children: [
                Expanded(
                  child: StatCard(
                    module: AppModule.tickets,
                    icon: AppIcons.confirmationNumber,
                    count: 14,
                    title: 'Açık talep',
                    openLabel: 'Açık talep listesini aç',
                    trend: const [6, 9, 7, 12, 10, 14],
                    trendLabel: 'Son 6 ayda açılan',
                    onTap: () {},
                  ),
                ),
                Expanded(
                  child: StatCard(
                    module: AppModule.assets,
                    icon: AppIcons.devices,
                    count: 3,
                    title: 'Arızalı',
                    openLabel: 'Arızalı listesini aç',
                    note: 'Onarım bekleyen cihazlar',
                    isAlert: true,
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ),
          for (final (type, title, details, label) in _rows)
            AppListRow(
              leading: IconBox(
                icon: type.icon,
                colors: type.colors(Theme.of(context).brightness),
              ),
              title: title,
              details: details,
              trailing: StatusChip(label: label, tone: _statuses[label]!),
              onTap: () {},
            ),
          SectionCard(
            title: 'Yaşam döngüsü',
            children: [
              AppTimeline(
                entries: [
                  TimelineEntry(
                    icon: AppIcons.build,
                    title: 'Bakım durumu değişti',
                    details: const ['Durum: Planlandı → Devam ediyor'],
                    time: DateTime(2026, 12, 26, 14, 30),
                    actor: 'Işıl İnce',
                    tone: StatusTone.warning,
                  ),
                  TimelineEntry(
                    icon: AppIcons.add,
                    title: 'Kaydedildi',
                    time: DateTime(2026, 12, 1, 9),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            runSpacing: AppSizes.lg,
            children: [
              for (final kind in IllustrationKind.values)
                AppIllustration(
                  kind: kind,
                  module: kind == IllustrationKind.introTickets
                      ? AppModule.tickets
                      : AppModule.general,
                ),
            ],
          ),
          const SkeletonList(rows: 2),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeFormatters();
    await loadAppFonts();
  });

  goldenScene('bilesen-panosu', () => const _Board(), phoneHeight: 1900);
}
