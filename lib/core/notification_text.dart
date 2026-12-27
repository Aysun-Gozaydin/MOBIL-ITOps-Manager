import '../models/app_notification.dart';
import '../models/enums.dart';
import 'formatters.dart';

// Bildirim metninin ekranda gösterilen hali (docs/modules/notifications.md
// "Metinlerin Türkçeleştirilmesi"). Metni veritabanı yazar (04_functions.sql, 05_triggers.sql):
// içinde ham durum adı, ISO tarih ve üretildiği günden sonra yanlış kalan gün sayısı vardır.

const _isoDate = r'(\d{4}-\d{2}-\d{2})';

final _statusChange = RegExp(r'^Talep durumu: (\S+) -> (\S+)$');
final _warranty = RegExp(
  '^(.+ garantisi )$_isoDate( tarihinde bitiyor) \\(-?\\d+ gün kaldı\\)\\.\$',
);
final _upcoming = RegExp('^(.+ için bakım )$_isoDate( tarihinde planlı)\\.\$');
final _overdue = RegExp(
  '^(.+ için bakım )$_isoDate( tarihinde yapılmalıydı) '
  '\\(-?\\d+ gün gecikme\\)\\.\$',
);

/// Düzenleme türe göre yapılır: talep başlığı gibi kullanıcının yazdığı metne dokunulmaz.
/// Beklenen biçim tutmazsa metin olduğu gibi döner.
String? notificationText(AppNotification notification) {
  final message = notification.message;
  if (message == null) return null;
  return switch (notification.type) {
    NotificationType.ticketStatusChanged => _statusText(message),
    NotificationType.warrantyExpiring => _dateText(message, _warranty),
    NotificationType.maintenanceUpcoming => _dateText(message, _upcoming),
    NotificationType.maintenanceOverdue => _dateText(message, _overdue),
    NotificationType.ticketAssigned ||
    NotificationType.assetAssigned ||
    NotificationType.general => message,
  };
}

String _statusText(String message) {
  final match = _statusChange.firstMatch(message);
  if (match == null) return message;
  final from = _statusLabel(match[1]!);
  final to = _statusLabel(match[2]!);
  // Tanınmayan ham ad ekrana çıkmaz.
  if (from == null || to == null) return 'Talebinizin durumu değişti.';
  return 'Talep durumu: $from → $to';
}

String? _statusLabel(String apiValue) {
  for (final status in TicketStatus.values) {
    if (status.apiValue == apiValue) return status.label;
  }
  return null;
}

String _dateText(String message, RegExp pattern) {
  final match = pattern.firstMatch(message);
  if (match == null) return message;
  return '${match[1]}${formatDate(DateTime.parse(match[2]!))}${match[3]}.';
}
