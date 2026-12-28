import '../models/app_notification.dart';
import '../models/enums.dart';
import 'app_menu.dart';
import 'permissions.dart';

/// Bildirime dokununca açılacak adres (FR-45). Bağlantı yoksa veya rol o ekranı açamıyorsa null.
///
/// Bakım bildirimi cihazı da taşır; bakım numarası yoksa veya rol bakımı göremiyorsa cihaz açılır.
String? notificationTarget(AppNotification notification, UserRole role) {
  final ticketId = notification.ticketId;
  if (ticketId != null) {
    return can(role, AppAction.ticketView)
        ? '${AppSection.tickets.route}/$ticketId'
        : null;
  }
  final maintenanceId = notification.maintenanceId;
  if (maintenanceId != null && can(role, AppAction.maintenanceView)) {
    return '${AppSection.maintenance.route}/$maintenanceId';
  }
  final assetId = notification.assetId;
  if (assetId != null) {
    return can(role, AppAction.assetView)
        ? '${AppSection.assets.route}/$assetId'
        : null;
  }
  return null;
}
