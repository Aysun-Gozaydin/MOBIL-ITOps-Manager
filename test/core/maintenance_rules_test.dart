import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/maintenance_rules.dart';
import 'package:itops_mobile/models/enums.dart';

const _staff = [UserRole.admin, UserRole.itStaff];

void main() {
  // `database/05_triggers.sql` içindeki fn_maintenance_guard'dan elle yazıldı.
  const allowed = {
    MaintenanceStatus.planned: {
      MaintenanceStatus.inProgress,
      MaintenanceStatus.cancelled,
    },
    MaintenanceStatus.inProgress: {
      MaintenanceStatus.waiting,
      MaintenanceStatus.completed,
      MaintenanceStatus.cancelled,
    },
    MaintenanceStatus.waiting: {
      MaintenanceStatus.inProgress,
      MaintenanceStatus.completed,
      MaintenanceStatus.cancelled,
    },
    MaintenanceStatus.completed: <MaintenanceStatus>{},
    MaintenanceStatus.cancelled: <MaintenanceStatus>{},
  };

  test('T04 durum geçişleri veritabanı kuralıyla aynıdır (FR-39)', () {
    expect(allowed.keys, unorderedEquals(MaintenanceStatus.values));
    for (final MapEntry(key: from, value: targets) in allowed.entries) {
      for (final role in _staff) {
        final next = nextMaintenanceStatuses(role, from);
        expect(next.toSet(), targets, reason: '$role $from');
        expect(next, hasLength(targets.length));
      }
      expect(nextMaintenanceStatuses(UserRole.employee, from), isEmpty);
    }
  });

  test('T04 birincil işlem: Başlat, Tamamla, Devam et (FR-39)', () {
    MaintenanceStatus first(MaintenanceStatus from) =>
        nextMaintenanceStatuses(UserRole.itStaff, from).first;
    expect(first(MaintenanceStatus.planned), MaintenanceStatus.inProgress);
    expect(first(MaintenanceStatus.inProgress), MaintenanceStatus.completed);
    expect(first(MaintenanceStatus.waiting), MaintenanceStatus.inProgress);
  });

  test('T04 kapanan kayıt düzenlenmez (FR-40)', () {
    for (final status in MaintenanceStatus.values) {
      final isOpen = allowed[status]!.isNotEmpty;
      for (final role in _staff) {
        expect(canUpdateMaintenance(role, status), isOpen, reason: '$status');
      }
      expect(canUpdateMaintenance(UserRole.employee, status), isFalse);
    }
  });

  test('T04 emekli cihaza plan yapılmaz; ADMIN\'e bakım atanmaz (FR-38)', () {
    for (final status in AssetStatus.values) {
      for (final role in _staff) {
        expect(
          canPlanMaintenance(role, status),
          status != AssetStatus.retired,
          reason: '$status',
        );
      }
      expect(canPlanMaintenance(UserRole.employee, status), isFalse);
    }
    expect(canBeAssignedMaintenance(UserRole.itStaff), isTrue);
    expect(canBeAssignedMaintenance(UserRole.admin), isFalse);
    expect(canBeAssignedMaintenance(UserRole.employee), isFalse);
  });
}
