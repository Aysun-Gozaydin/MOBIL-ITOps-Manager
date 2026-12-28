import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/core/notification_target.dart';
import 'package:itops_mobile/core/notification_text.dart';
import 'package:itops_mobile/models/app_notification.dart';
import 'package:itops_mobile/models/enums.dart';

import '../fakes/sample_notifications.dart';

void main() {
  setUpAll(initializeFormatters);

  String? text(String type, String? message) => notificationText(
    AppNotification.fromJson(notificationJson(type: type, message: message)),
  );

  test('T02 metinler Türkçeleşir, eskiyen gün sayısı atılır (FR-41)', () {
    for (final (type, message, expected) in [
      (
        'TICKET_STATUS_CHANGED',
        'Talep durumu: OPEN -> IN_PROGRESS',
        'Talep durumu: Açık → İşlemde',
      ),
      (
        'TICKET_STATUS_CHANGED',
        'Talep durumu: IN_PROGRESS -> WAITING',
        'Talep durumu: İşlemde → Beklemede',
      ),
      (
        'TICKET_STATUS_CHANGED',
        'Talep durumu: RESOLVED -> CLOSED',
        'Talep durumu: Çözüldü → Kapalı',
      ),
      (
        'WARRANTY_EXPIRING',
        'Dell Latitude 5440 garantisi 2027-01-07 tarihinde bitiyor '
            '(20 gün kaldı).',
        'Dell Latitude 5440 garantisi 07.01.2027 tarihinde bitiyor.',
      ),
      (
        'MAINTENANCE_UPCOMING',
        'A-0010 için bakım 2026-12-23 tarihinde planlı.',
        'A-0010 için bakım 23.12.2026 tarihinde planlı.',
      ),
      (
        'MAINTENANCE_OVERDUE',
        'A-0009 için bakım 2026-12-13 tarihinde yapılmalıydı (5 gün gecikme).',
        'A-0009 için bakım 13.12.2026 tarihinde yapılmalıydı.',
      ),
      (
        'ASSET_ASSIGNED',
        'A-0001 etiketli cihaz adınıza zimmetlendi.',
        'A-0001 etiketli cihaz adınıza zimmetlendi.',
      ),
    ]) {
      expect(text(type, message), expected);
    }
  });

  test('T02 kullanıcının yazdığı talep başlığına dokunulmaz (FR-41)', () {
    const title = 'Talep durumu: OPEN -> CLOSED';
    expect(text('TICKET_ASSIGNED', title), title);
  });

  test('T02 tanınmayan durum adı gösterilmez; tutmayan biçim ve boş metin '
      'olduğu gibi kalır (NFR-04)', () {
    expect(
      text('TICKET_STATUS_CHANGED', 'Talep durumu: OPEN -> ARCHIVED'),
      'Talebinizin durumu değişti.',
    );
    expect(text('TICKET_STATUS_CHANGED', 'Başka metin'), 'Başka metin');
    expect(text('WARRANTY_EXPIRING', 'Garanti bitti.'), 'Garanti bitti.');
    expect(text('MAINTENANCE_OVERDUE', null), isNull);
  });

  test('T02 metin kalıpları veritabanındaki kaynakla aynıdır (FR-41)', () {
    final functions = File('database/04_functions.sql').readAsStringSync();
    final triggers = File('database/05_triggers.sql').readAsStringSync();
    for (final part in [
      "' garantisi '",
      "' tarihinde bitiyor ('",
      "' gün kaldı).'",
      "' için bakım '",
      "' tarihinde planlı.'",
      "' tarihinde yapılmalıydı ('",
      "' gün gecikme).'",
    ]) {
      expect(functions, contains(part));
    }
    expect(
      triggers,
      contains("'Talep durumu: ' || OLD.status || ' -> ' || NEW.status"),
    );
  });

  test('T03 hedef: talep, cihaz veya yok; üç rolde (FR-45)', () {
    const expected = {
      NotificationType.ticketStatusChanged: '/tickets/12',
      NotificationType.ticketAssigned: '/tickets/18',
      NotificationType.assetAssigned: '/assets/1',
      NotificationType.maintenanceOverdue: '/maintenance/6',
      NotificationType.maintenanceUpcoming: '/maintenance/7',
      NotificationType.warrantyExpiring: '/assets/4',
      NotificationType.general: null,
    };
    for (final role in UserRole.values) {
      for (final json in allNotificationTypes()) {
        final item = AppNotification.fromJson(json);
        // Çalışan bakım ekranlarını açamaz; elindeki cihazı açar.
        final target = role == UserRole.employee && item.maintenanceId != null
            ? '/assets/${item.assetId}'
            : expected[item.type];
        expect(notificationTarget(item, role), target);
      }
    }
  });

  test('T05 numarası olmayan bakım bildirimi cihazı açar (FR-45)', () {
    final item = AppNotification.fromJson(
      notificationJson(type: 'MAINTENANCE_OVERDUE', ticketId: null, assetId: 9),
    );
    expect(notificationTarget(item, UserRole.admin), '/assets/9');
  });

  test('T03 bağlantısı olmayan bildirim hiçbir yere gitmez (FR-45)', () {
    for (final type in NotificationType.values) {
      final item = AppNotification.fromJson(
        notificationJson(type: type.apiValue, ticketId: null),
      );
      expect(notificationTarget(item, UserRole.admin), isNull);
    }
  });
}
