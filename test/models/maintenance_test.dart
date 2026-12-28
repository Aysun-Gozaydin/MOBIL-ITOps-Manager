import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/maintenance.dart';
import 'package:itops_mobile/models/maintenance_filters.dart';

import '../fakes/sample_maintenance.dart';

void main() {
  group('T01 model (FR-37)', () {
    test('dolu kayıt', () {
      final item = MaintenanceItem.fromJson(
        maintenanceJson(
          type: 'CORRECTIVE',
          status: 'COMPLETED',
          startedDate: '2026-12-30',
          completedDate: '2026-12-31',
          cost: 1850.5,
          coveredByWarranty: true,
          serviceProvider: 'Anadolu Bilişim',
          partsReplaced: 'Fan',
          ticketId: 12,
          faultId: 8,
        ),
      );
      expect((item.id, item.assetId, item.assetTag), (5, 1, 'A-0001'));
      expect(item.assetModel, 'Dell Latitude 5440');
      expect(item.type, MaintenanceType.corrective);
      expect(item.status, MaintenanceStatus.completed);
      expect(item.scheduledDate, DateTime(2026, 12, 30));
      expect(item.startedDate, DateTime(2026, 12, 30));
      expect(item.completedDate, DateTime(2026, 12, 31));
      expect((item.assigneeId, item.assigneeName), (3, 'Mehmet Kaya'));
      expect((item.cost, item.coveredByWarranty), (1850.5, true));
      expect(item.serviceProvider, 'Anadolu Bilişim');
      expect(item.description, 'Toz temizliği');
      expect(item.partsReplaced, 'Fan');
      expect((item.ticketId, item.faultId), (12, 8));
      expect(item.isOverdue, isFalse);
    });

    test('boş alanlar null kalır; "Gecikti" cevaptan okunur', () {
      final item = MaintenanceItem.fromJson(
        maintenanceJson(
          assignedToId: null,
          assigneeName: null,
          description: null,
          overdue: true,
          // Tarih ileride olsa da telefonda hesap yapılmaz.
          scheduledDate: '2099-01-01',
        ),
      );
      expect([
        item.startedDate,
        item.completedDate,
        item.assigneeId,
        item.assigneeName,
        item.cost,
        item.serviceProvider,
        item.description,
        item.partsReplaced,
        item.ticketId,
        item.faultId,
      ], everyElement(isNull));
      expect(item.isOverdue, isTrue);
    });

    test('eksik zorunlu alan ve bilinmeyen durum hatadır', () {
      for (final key in [
        'maintenanceId',
        'assetId',
        'assetTag',
        'assetModel',
        'maintenanceType',
        'status',
        'scheduledDate',
        'coveredByWarranty',
        'overdue',
      ]) {
        expect(
          () => MaintenanceItem.fromJson(maintenanceJson()..remove(key)),
          throwsA(anything),
          reason: key,
        );
      }
      expect(
        () => MaintenanceItem.fromJson(maintenanceJson(status: 'YOK')),
        throwsA(anything),
      );
    });

    test('detay: ilk satırda önceki durum yoktur (FR-39)', () {
      final detail = MaintenanceDetail.fromJson(
        maintenanceDetailJson(maintenanceJson(status: 'IN_PROGRESS'), [
          maintenanceEventJson('PLANNED'),
          maintenanceEventJson('IN_PROGRESS', id: 2, oldStatus: 'PLANNED'),
        ]),
      );
      expect(detail.item.status, MaintenanceStatus.inProgress);
      expect(
        [for (final e in detail.history) (e.id, e.oldStatus, e.newStatus)],
        [
          (1, null, MaintenanceStatus.planned),
          (2, MaintenanceStatus.planned, MaintenanceStatus.inProgress),
        ],
      );
      expect(detail.history.first.changedByName, 'Elif Demir');
    });
  });

  group('T03 süzgeçler (FR-37)', () {
    final now = DateTime.utc(2026, 12, 28, 9);

    Map<String, dynamic> query(MaintenanceFilters filters) =>
        filters.toQuery(now);

    test('dokuz durum seçeneğinin isteği', () {
      const asc = {'sort': 'scheduledDate,asc'};
      const expected = <MaintenanceStatusFilter?, Map<String, dynamic>>{
        null: {},
        MaintenanceStatusFilter.open: {'open': true, ...asc},
        MaintenanceStatusFilter.overdue: {
          'status': 'PLANNED',
          'to': '2026-12-27',
          ...asc,
        },
        MaintenanceStatusFilter.upcoming: {
          'status': 'PLANNED',
          'from': '2026-12-28',
          'to': '2027-01-27',
          ...asc,
        },
        MaintenanceStatusFilter.planned: {'status': 'PLANNED', ...asc},
        MaintenanceStatusFilter.inProgress: {'status': 'IN_PROGRESS', ...asc},
        MaintenanceStatusFilter.waiting: {'status': 'WAITING', ...asc},
        MaintenanceStatusFilter.completed: {'status': 'COMPLETED'},
        MaintenanceStatusFilter.cancelled: {'status': 'CANCELLED'},
      };
      expect(expected, hasLength(MaintenanceStatusFilter.values.length + 1));
      for (final MapEntry(key: status, value: sent) in expected.entries) {
        expect(
          query(MaintenanceFilters(status: status)),
          sent,
          reason: '$status',
        );
      }
    });

    test('tür, bana atanan, cihaz ve arama birlikte gider', () {
      expect(
        query(
          const MaintenanceFilters(
            query: ' A-0001 ',
            type: MaintenanceType.corrective,
            mine: true,
            assetId: 285,
          ),
        ),
        {'q': 'A-0001', 'type': 'CORRECTIVE', 'mine': true, 'assetId': 285},
      );
    });

    test('gün sunucunundur: Türkiye\'de 01.30 iken UTC hâlâ önceki gündür', () {
      final night = DateTime.parse('2026-12-28T01:30:00+03:00');
      expect(
        const MaintenanceFilters(status: MaintenanceStatusFilter.overdue)
            .toQuery(night)['to'],
        '2026-12-26',
      );
      expect(
        const MaintenanceFilters(status: MaintenanceStatusFilter.upcoming)
            .toQuery(night)['from'],
        '2026-12-27',
      );
    });

    test('ay ve yıl sonu', () {
      String to(DateTime now) =>
          const MaintenanceFilters(status: MaintenanceStatusFilter.overdue)
                  .toQuery(now)['to']
              as String;
      expect(to(DateTime.utc(2027, 1, 1)), '2026-12-31');
      expect(to(DateTime.utc(2028, 3, 1)), '2028-02-29');
    });

    test('adresteki değerler: kart, "Tümünü gör", menü ve cihaz (FR-12)', () {
      MaintenanceStatusFilter? status(String? name, [int? assetId]) =>
          MaintenanceFilters.initial(name: name, assetId: assetId).status;
      expect(status('overdue'), MaintenanceStatusFilter.overdue);
      expect(status('upcoming'), MaintenanceStatusFilter.upcoming);
      expect(status('all'), isNull);
      expect(status(null), MaintenanceStatusFilter.open);
      expect(status('yok'), MaintenanceStatusFilter.open);
      expect(status(null, 285), isNull);
      expect(MaintenanceFilters.initial(assetId: 285).assetId, 285);
    });

    test('copyWith süzgeci hem değiştirir hem kaldırır', () {
      const filters = MaintenanceFilters(
        query: 'fan',
        status: MaintenanceStatusFilter.open,
        type: MaintenanceType.preventive,
        mine: true,
        assetId: 1,
      );
      final cleared = filters.copyWith(
        query: '',
        status: () => null,
        type: () => null,
        mine: false,
        assetId: () => null,
      );
      expect(cleared.isEmpty, isTrue);
      final same = filters.copyWith();
      expect(
        (same.query, same.status, same.type, same.mine, same.assetId),
        (
          'fan',
          MaintenanceStatusFilter.open,
          MaintenanceType.preventive,
          true,
          1,
        ),
      );
    });
  });
}
