import 'enums.dart';

/// Durum filtresi. İlk seçenek ana sayfadaki "Açık talep" sayısının kapsadığı üç durumdur.
enum TicketStatusFilter {
  unresolved('Çözülmemiş'),
  open('Açık', TicketStatus.open),
  inProgress('İşlemde', TicketStatus.inProgress),
  waiting('Beklemede', TicketStatus.waiting),
  resolved('Çözüldü', TicketStatus.resolved),
  closed('Kapalı', TicketStatus.closed);

  const TicketStatusFilter(this.label, [this.status]);

  final String label;

  /// [unresolved] için null: backend'e `open=true` gider.
  final TicketStatus? status;
}

/// Öncelik filtresi. Backend tek öncelik süzer; "Acil" iki listeyi sırayla okur (iş kuralı 9).
enum TicketPriorityFilter {
  urgent('Acil', [TicketPriority.critical, TicketPriority.high]),
  critical('Kritik', [TicketPriority.critical]),
  high('Yüksek', [TicketPriority.high]),
  medium('Orta', [TicketPriority.medium]),
  low('Düşük', [TicketPriority.low]);

  const TicketPriorityFilter(this.label, this.priorities);

  final String label;

  /// Okunma sırasıyla.
  final List<TicketPriority> priorities;
}

enum TicketAssignmentFilter {
  mine('Bana atanan'),
  unassigned('Atanmamış');

  const TicketAssignmentFilter(this.label);

  final String label;
}

/// Talep listesinin araması ve filtreleri (FR-29).
class TicketFilters {
  const TicketFilters({
    this.query = '',
    this.status,
    this.priority,
    this.assignment,
  });

  final String query;
  final TicketStatusFilter? status;
  final TicketPriorityFilter? priority;
  final TicketAssignmentFilter? assignment;

  bool get isEmpty =>
      query.isEmpty && status == null && priority == null && assignment == null;
}
