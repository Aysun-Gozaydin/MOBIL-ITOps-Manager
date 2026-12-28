import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';

/// docs/06 "Ekran ve işlem bazında yetki tablosu"nun satır satır kopyası.
/// Sütunlar: ADMIN, IT_STAFF, EMPLOYEE. "Kendi" hücreleri rol açısından izinlidir (true).
/// Backend'deki PermissionMatrixIntegrationTest aynı tabloyu canlı API ile dener.
const _table = <(AppAction, bool, bool, bool)>[
  // Cihazlar
  // docs/06'daki kategori ve departman listesinin AppAction'ı yoktur: iki uç yetkili
  // ekranların seçim listesidir. Yönetim ekranları tablonun sonundadır.
  (AppAction.assetListAll, true, true, false),
  (AppAction.assetListOwn, true, true, true),
  (AppAction.assetView, true, true, true), // EMPLOYEE: kendi, fiyatsız
  (AppAction.assetCreate, true, true, false),
  (AppAction.assetUpdate, true, true, false),
  (AppAction.assetChangeStatus, true, true, false),
  (AppAction.assetChangeLocation, true, false, false),
  (AppAction.assetTimeline, true, true, false),
  // Zimmet
  (AppAction.assignmentListAll, true, true, false),
  (AppAction.assignmentListOwn, true, true, true),
  (AppAction.assignmentView, true, true, true), // EMPLOYEE: kendi
  (AppAction.assignmentCreate, true, true, false),
  (AppAction.assignmentAcknowledge, true, true, true), // herkes: kendi
  (AppAction.assignmentReturn, true, true, false),
  (AppAction.assignmentTransfer, true, true, false),
  // Destek talepleri
  (AppAction.ticketList, true, true, true), // EMPLOYEE: kendi
  (AppAction.ticketView, true, true, true), // EMPLOYEE: kendi
  (AppAction.ticketCreate, true, true, true),
  (AppAction.ticketChoosePriority, true, true, false), // "öncelik seçemez"
  (AppAction.commentCreate, true, true, true), // EMPLOYEE: kendi talebine
  (AppAction.commentDelete, true, true, true), // ADMIN dışı: kendi yorumu
  (AppAction.ticketUpdate, true, true, false),
  (AppAction.ticketAssign, true, true, false),
  (AppAction.ticketChangeStatus, true, true, false),
  // Bakım
  (AppAction.maintenanceView, true, true, false),
  (AppAction.maintenanceCreate, true, true, false),
  (AppAction.maintenanceChangeStatus, true, true, false),
  (AppAction.maintenanceUpdate, true, true, false),
  // Bildirimler (herkes kendi)
  (AppAction.notificationList, true, true, true),
  (AppAction.notificationMarkRead, true, true, true),
  (AppAction.notificationDelete, true, true, true),
  // Raporlar
  (AppAction.reportOwn, true, true, true),
  (AppAction.reportOverview, true, true, false),
  (AppAction.reportCosts, true, false, false),
  // Kullanıcı, rol ve profil
  (AppAction.userView, true, true, false),
  (AppAction.userCreate, true, false, false),
  (AppAction.userChangeStatus, true, false, false),
  (AppAction.userChangeRole, true, false, false),
  (AppAction.profileView, true, true, true),
  (AppAction.profileUpdate, true, true, true),
  // Yönetim ekranları
  (AppAction.categoryManage, true, true, false),
  (AppAction.departmentManage, true, false, false),
  (AppAction.auditView, true, false, false),
];

void main() {
  test('tablo bütün AppAction değerlerini bir kez kapsar', () {
    final actions = _table.map((row) => row.$1).toList();
    expect(actions.toSet(), AppAction.values.toSet());
    expect(
      actions.length,
      AppAction.values.length,
      reason: 'tekrar eden satır var',
    );
  });

  for (final (action, admin, itStaff, employee) in _table) {
    test(
      '${action.name}: ADMIN=$admin, IT_STAFF=$itStaff, EMPLOYEE=$employee',
      () {
        expect(can(UserRole.admin, action), admin);
        expect(can(UserRole.itStaff, action), itStaff);
        expect(can(UserRole.employee, action), employee);
      },
    );
  }
}
