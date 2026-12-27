/// `GET /notifications` cevabındaki bir satır (backend `NotificationItem`).
Map<String, dynamic> notificationJson({
  int id = 1,
  String type = 'TICKET_STATUS_CHANGED',
  String severity = 'INFO',
  String title = 'Talebiniz güncellendi: #12',
  String? message = 'Talep durumu: OPEN -> IN_PROGRESS',
  int? assetId,
  int? ticketId = 12,
  int? maintenanceId,
  bool read = false,
  String createdAt = '2026-12-27T09:32:34.118736Z',
}) => {
  'notificationId': id,
  'notificationType': type,
  'severity': severity,
  'title': title,
  'message': message,
  'assetId': assetId,
  'assetTag': assetId == null ? null : 'A-000$assetId',
  'ticketId': ticketId,
  'maintenanceId': maintenanceId,
  'read': read,
  'readAt': read ? '2026-12-27T10:00:00Z' : null,
  'createdAt': createdAt,
};

/// Yedi türün hepsi, veritabanının yazdığı metinlerle (04_functions.sql, 05_triggers.sql).
List<Map<String, dynamic>> allNotificationTypes() => [
  notificationJson(id: 7),
  notificationJson(
    id: 6,
    type: 'TICKET_ASSIGNED',
    severity: 'WARNING',
    title: 'Size talep atandı: #18',
    message: 'Ortak yazıcı kâğıt sıkıştırıyor',
    ticketId: 18,
  ),
  notificationJson(
    id: 5,
    type: 'ASSET_ASSIGNED',
    title: 'Size cihaz zimmetlendi: A-0001',
    message: 'A-0001 etiketli cihaz adınıza zimmetlendi.',
    ticketId: null,
    assetId: 1,
    read: true,
  ),
  notificationJson(
    id: 4,
    type: 'MAINTENANCE_OVERDUE',
    severity: 'CRITICAL',
    title: 'Bakım gecikti: A-0009',
    message:
        'A-0009 için bakım 2026-12-13 tarihinde yapılmalıydı (5 gün gecikme).',
    ticketId: null,
    assetId: 9,
    maintenanceId: 6,
  ),
  notificationJson(
    id: 3,
    type: 'MAINTENANCE_UPCOMING',
    title: 'Yaklaşan bakım: A-0010',
    message: 'A-0010 için bakım 2026-12-23 tarihinde planlı.',
    ticketId: null,
    assetId: 10,
    maintenanceId: 7,
    read: true,
  ),
  notificationJson(
    id: 2,
    type: 'WARRANTY_EXPIRING',
    severity: 'CRITICAL',
    title: 'Garanti bitiyor: A-0004',
    message:
        'Dell Latitude 5440 garantisi 2027-01-07 tarihinde bitiyor '
        '(20 gün kaldı).',
    ticketId: null,
    assetId: 4,
    read: true,
  ),
  notificationJson(
    id: 1,
    type: 'GENERAL',
    title: 'Sistem duyurusu',
    message: null,
    ticketId: null,
    read: true,
  ),
];
