import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/app_notification.dart';
import 'package:itops_mobile/models/enums.dart';

import '../fakes/sample_notifications.dart';

void main() {
  test('T01 dolu ve boş bağlantılar okunur (FR-41, FR-45)', () {
    final all = [
      for (final json in allNotificationTypes()) AppNotification.fromJson(json),
    ];
    expect({for (final n in all) n.type}, NotificationType.values.toSet());
    final overdue = all.firstWhere(
      (n) => n.type == NotificationType.maintenanceOverdue,
    );
    expect(
      (overdue.assetId, overdue.ticketId, overdue.maintenanceId),
      (9, null, 6),
    );
    expect(
      (overdue.severity, overdue.isRead),
      (NotificationSeverity.critical, false),
    );
    expect(all.last.message, isNull);
    expect(all.first.createdAt.isUtc, isTrue);
  });

  test('T01 bilinmeyen tür ve önem listeyi bozmaz (FR-41)', () {
    final item = AppNotification.fromJson(
      notificationJson(type: 'YENI_TUR', severity: 'YENI'),
    );
    expect(item.type, NotificationType.general);
    expect(item.severity, NotificationSeverity.info);
  });

  test('T01 zorunlu alan eksikse hata olur (FR-41)', () {
    for (final key in [
      'notificationId',
      'notificationType',
      'severity',
      'title',
      'read',
      'createdAt',
    ]) {
      expect(
        () => AppNotification.fromJson(notificationJson()..remove(key)),
        throwsA(anything),
        reason: key,
      );
    }
  });

  test('T01 okundu kopyası yalnızca okunmayı değiştirir (FR-43)', () {
    final item = AppNotification.fromJson(notificationJson(assetId: 3));
    final read = item.asRead();
    expect(read.isRead, isTrue);
    expect(
      (read.id, read.type, read.title, read.message, read.assetId),
      (item.id, item.type, item.title, item.message, item.assetId),
    );
    expect((read.ticketId, read.createdAt), (item.ticketId, item.createdAt));
  });
}
