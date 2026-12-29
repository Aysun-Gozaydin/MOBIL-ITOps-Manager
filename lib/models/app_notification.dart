import 'enums.dart';

/// Kullanıcının bir bildirimi: backend `NotificationItem` (FR-41).
/// Flutter'ın kendi `Notification` sınıfıyla karışmasın diye bu ad seçildi.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.isRead,
    required this.createdAt,
    this.message,
    this.assetId,
    this.ticketId,
    this.maintenanceId,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: (json['notificationId'] as num).toInt(),
        type: NotificationType.fromApi(json['notificationType'] as String),
        severity: NotificationSeverity.fromApi(json['severity'] as String),
        title: json['title'] as String,
        message: json['message'] as String?,
        assetId: (json['assetId'] as num?)?.toInt(),
        ticketId: (json['ticketId'] as num?)?.toInt(),
        maintenanceId: (json['maintenanceId'] as num?)?.toInt(),
        isRead: json['read'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  /// Telefondaki kopya (FR-63). Bütün alanları satırda veya ilgili kayda giderken kullanılır.
  Map<String, dynamic> toCacheJson() => {
    'notificationId': id,
    'notificationType': type.apiValue,
    'severity': severity.apiValue,
    'title': title,
    'message': message,
    'assetId': assetId,
    'ticketId': ticketId,
    'maintenanceId': maintenanceId,
    'read': isRead,
    'createdAt': createdAt.toIso8601String(),
  };

  final int id;
  final NotificationType type;
  final NotificationSeverity severity;
  final String title;

  /// Sunucudan gelen ham metin. Ekranda `notificationText()` ile gösterilir.
  final String? message;

  final int? assetId;
  final int? ticketId;
  final int? maintenanceId;
  final bool isRead;
  final DateTime createdAt;

  AppNotification asRead() => AppNotification(
    id: id,
    type: type,
    severity: severity,
    title: title,
    message: message,
    assetId: assetId,
    ticketId: ticketId,
    maintenanceId: maintenanceId,
    isRead: true,
    createdAt: createdAt,
  );
}
