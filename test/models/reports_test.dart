import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/reports.dart';

import '../fakes/sample_reports.dart';

/// Listenin ilk satırından alanı siler.
Map<String, dynamic> _without(
  Map<String, dynamic> json,
  String list,
  String field,
) => {
  ...json,
  list: [
    {...(json[list] as List).first as Map<String, dynamic>}..remove(field),
  ],
};

void main() {
  group('T14 modeller (FR-46, FR-47, K13)', () {
    test('cihaz raporu cevaptaki değerleri taşır', () {
      final report = InventoryReport.fromJson(inventoryReportJson());
      expect(report.statuses.first, (status: AssetStatus.assigned, count: 62));
      expect(report.categories.first, (name: 'Dizüstü Bilgisayar', count: 55));
      expect(report.categories.last, (name: 'Sunucu', count: 0));
    });

    test('talep raporu: ay ayın ilk günüdür, ortalama süre boş gelebilir', () {
      final report = TicketReport.fromJson(ticketReportJson());
      expect(report.trend, hasLength(6));
      expect(report.trend.last, (
        month: DateTime(2026, 12),
        opened: 21,
        resolved: 9,
      ));
      expect(report.categories.first.averageHours, 30.5);
      expect(report.categories.last.averageHours, isNull);
    });

    test('maliyet raporu bakım maliyetine göre sıralanır', () {
      final report = CostReport.fromJson(costReportJson());
      expect(
        [for (final c in report.categories) (c.name, c.maintenanceCost)],
        [('Yazıcı', 28700), ('Dizüstü Bilgisayar', 12300.5), ('Aksesuar', 0)],
      );
      expect(report.topAssets.first, (
        assetId: 1,
        tag: 'YZ-0018',
        name: 'HP LaserJet M404',
        cost: 20450,
      ));
    });

    test('boş listeler hata değildir', () {
      final inventory = InventoryReport.fromJson({
        'assetStatus': <Object>[],
        'categories': <Object>[],
        'departmentDistribution': <Object>[],
      });
      expect((inventory.total, inventory.unassigned), (0, 0));
      expect(
        TicketReport.fromJson({'trend': <Object>[], 'byCategory': <Object>[]})
            .total,
        0,
      );
      expect(
        MaintenanceReport.fromJson({'schedule': <Object>[], 'due': <Object>[]})
            .openCount,
        0,
      );
      expect(
        CostReport.fromJson({
          'byCategory': <Object>[],
          'topMaintenanceCost': <Object>[],
        }).totalMaintenanceCost,
        0,
      );
    });

    final reads = {
      InventoryReport.fromJson: (
        inventoryReportJson(),
        [
          ('assetStatus', 'count'),
          ('categories', 'count'),
          ('departmentDistribution', 'assetCount'),
        ],
      ),
      TicketReport.fromJson: (
        ticketReportJson(),
        [('trend', 'opened'), ('trend', 'resolved'), ('byCategory', 'open')],
      ),
      MaintenanceReport.fromJson: (
        maintenanceReportJson(),
        [
          ('schedule', 'overdue'),
          ('schedule', 'daysUntil'),
          ('due', 'daysOverdue'),
          ('due', 'hasPendingPlan'),
        ],
      ),
      CostReport.fromJson: (
        costReportJson(),
        [
          ('byCategory', 'maintenanceCost'),
          ('topMaintenanceCost', 'maintenanceCost'),
        ],
      ),
    };
    for (final MapEntry(key: read, value: (json, fields)) in reads.entries) {
      for (final (list, field) in fields) {
        test('$list.$field eksikse 0 yazılmaz, hata olur', () {
          expect(() => read(_without(json, list, field)), throwsA(anything));
        });
      }
    }
  });

  group('T15 hesaplar (FR-46, FR-47, K13)', () {
    test('cihaz: toplam emeklileri sayar; birimler toplanıp sıralanır', () {
      final report = InventoryReport.fromJson(inventoryReportJson());
      expect((report.total, report.unassigned), (151, 44));
      expect(report.countOf(AssetStatus.available), 60);
      expect(report.departments, [
        (name: 'Muhasebe', personal: 30, shared: 28),
        (name: 'İnsan Kaynakları', personal: 21, shared: 0),
        (name: 'Bilgi İşlem', personal: 1, shared: 14),
      ]);
    });

    test('cevapta olmayan durum 0 sayılır', () {
      final report = InventoryReport.fromJson({
        ...inventoryReportJson(),
        'assetStatus': [
          {'status': 'AVAILABLE', 'count': 4},
        ],
      });
      expect(report.countOf(AssetStatus.faulty), 0);
    });

    test('talep: toplam ve açık, kategorilerin toplamıdır', () {
      final report = TicketReport.fromJson(ticketReportJson());
      expect((report.total, report.open), (140, 26));
    });

    test('bakım: geciken plan "Planlandı" içinde sayılmaz; bugün dolan süre '
        'geçmiş sayılmaz', () {
      final report = MaintenanceReport.fromJson(maintenanceReportJson());
      expect(
        (report.overdue, report.planned, report.inProgress, report.waiting),
        (9, 10, 4, 3),
      );
      // Sınırlar dahil: bugün ve 30. gün; süren ve bekleyen sayılmaz.
      expect(report.upcoming, 8);
      expect(report.openCount, 26);
      expect(
        (report.dueWithoutPlan, report.dueWithPlan, report.notDue),
        (37, 18, 52),
      );
    });

    test('100 satır gelirse liste kesilmiş sayılır', () {
      MaintenanceReport planned(int count) => MaintenanceReport.fromJson(
        maintenanceReportJson(overdue: 0, planned: count - 7),
      );
      expect(planned(99).isTruncated, isFalse);
      expect(planned(100).isTruncated, isTrue);
    });

    test('maliyet: toplamlar kategorilerin toplamıdır', () {
      final report = CostReport.fromJson(costReportJson());
      expect(report.totalMaintenanceCost, 41000.5);
      expect(report.totalPurchaseValue, 2768500);
    });
  });
}
