import '../../core/formatters.dart';
import '../../models/dashboard_summary.dart';
import '../../models/enums.dart';

// Ana sayfa başlığının metinleri (docs/modules/design-system.md P2). Saat dışarıdan verilir.

/// Şimdiki zaman; testte sabitlenir.
typedef Clock = DateTime Function();

String greetingFor(DateTime now) => switch (now.hour) {
  >= 5 && < 12 => 'Günaydın',
  >= 12 && < 18 => 'İyi günler',
  _ => 'İyi akşamlar',
};

String headerDetails(UserRole role, DateTime now) =>
    '${role.label} · ${formatLongDate(now)}';

/// Role göre kısa özet; sayılar backend'den gelmediyse null, tahmin yazılmaz.
/// Rol burada yetki için değil, hangi iki sayının öne çıkacağı için sorulur.
String? summaryLine(
  UserRole role, {
  MySummary? mine,
  OrgSummary? organization,
}) {
  if (mine != null) {
    return mine.assets == 0 && mine.openTickets == 0
        ? 'Kayıtlı cihaz veya açık talep yok'
        : '${mine.assets} cihaz · ${mine.openTickets} açık talep';
  }
  if (organization == null) return null;
  final (first, second, text) = role == UserRole.admin
      ? (
          organization.openTickets,
          organization.overdueMaintenance,
          '${organization.openTickets} açık talep · '
              '${organization.overdueMaintenance} geciken bakım',
        )
      : (
          organization.urgentOpenTickets,
          organization.unassignedTickets,
          '${organization.urgentOpenTickets} acil talep · '
              '${organization.unassignedTickets} atanmamış talep',
        );
  return first == 0 && second == 0 ? 'Bekleyen iş yok' : text;
}
