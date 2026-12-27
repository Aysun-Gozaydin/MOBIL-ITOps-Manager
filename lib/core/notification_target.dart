import '../models/app_notification.dart';
import '../models/enums.dart';
import 'app_menu.dart';
import 'permissions.dart';

/// Bildirime dokununca açılacak adres (FR-45). Bağlantı yoksa veya rol o ekranı açamıyorsa null.
///
/// Bakım bildirimleri cihazı da taşır ve Adım 12'ye kadar cihaz detayını açar; bakım detayı
/// yapılınca yalnızca burası değişir.
String? notificationTarget(AppNotification notification, UserRole role) {
  final ticketId = notification.ticketId;
  if (ticketId != null) {
    return can(role, AppAction.ticketView)
        ? '${AppSection.tickets.route}/$ticketId'
        : null;
  }
  final assetId = notification.assetId;
  if (assetId != null) {
    return can(role, AppAction.assetView)
        ? '${AppSection.assets.route}/$assetId'
        : null;
  }
  return null;
}
