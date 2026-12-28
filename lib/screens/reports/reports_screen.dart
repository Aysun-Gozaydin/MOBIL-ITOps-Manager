import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_menu.dart';
import '../../core/permissions.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import 'widgets/cost_report_tab.dart';
import 'widgets/inventory_report_tab.dart';
import 'widgets/maintenance_report_tab.dart';
import 'widgets/ticket_report_tab.dart';

/// Ekran 17: gerçek verili raporlar (FR-46, FR-47). Her sekme verisini ilk açıldığında ister.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    final tabs = <(String, Widget)>[
      ('Cihazlar', const InventoryReportTab()),
      ('Talepler', const TicketReportTab()),
      ('Bakım', const MaintenanceReportTab()),
      if (can(role, AppAction.reportCosts)) ('Maliyet', const CostReportTab()),
    ];
    final accent = context.moduleColors(AppModule.reports).accent;
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppSection.reports.label(role)),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: accent,
            indicatorColor: accent,
            tabs: [for (final (name, _) in tabs) Tab(text: name)],
          ),
        ),
        body: TabBarView(children: [for (final (_, tab) in tabs) tab]),
      ),
    );
  }
}
