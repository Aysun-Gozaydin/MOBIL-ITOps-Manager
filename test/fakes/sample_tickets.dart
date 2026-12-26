/// Backend cevap biçiminde talep örnekleri (alan adları `TicketDtos`'tan).
Map<String, dynamic> ticketItemJson({
  int id = 12,
  String title = 'Laptop ekranı titriyor',
  String status = 'OPEN',
  String priority = 'MEDIUM',
  String category = 'HARDWARE',
  int? assigneeId,
  String? assigneeName,
  int requesterId = 7,
  int ageHours = 30,
}) => {
  'ticketId': id,
  'title': title,
  'ticketType': 'INCIDENT',
  'category': category,
  'priority': priority,
  'status': status,
  'requesterId': requesterId,
  'requesterName': 'Ayşe Çelik',
  'requesterDepartment': 'Muhasebe',
  'assignedToId': assigneeId,
  'assigneeName': assigneeName,
  'assetId': 1,
  'assetTag': 'A-0001',
  'createdAt': '2026-12-25T07:00:00Z',
  'updatedAt': '2026-12-25T08:00:00Z',
  'resolvedAt': status == 'RESOLVED' || status == 'CLOSED'
      ? '2026-12-26T13:00:00Z'
      : null,
  'ageHours': ageHours,
};

Map<String, dynamic> commentJson({
  int id = 1,
  int authorId = 7,
  String author = 'Ayşe Çelik',
  String? role = 'EMPLOYEE',
  String body = 'Sabahları daha sık oluyor.',
}) => {
  'commentId': id,
  'authorId': authorId,
  'authorName': author,
  'authorRole': role,
  'body': body,
  'createdAt': '2026-12-25T07:30:00Z',
};

Map<String, dynamic> historyJson(
  String? from,
  String to, {
  String by = 'Ayşe Çelik',
  String at = '2026-12-25T07:00:00Z',
}) => {
  'historyId': 1,
  'oldStatus': from,
  'newStatus': to,
  'changedById': 7,
  'changedByName': by,
  'changedAt': at,
};

Map<String, dynamic> ticketDetailJson({
  Map<String, dynamic>? ticket,
  String? description = 'Ekran zaman zaman titriyor.',
  String? resolutionNote,
  int? resolutionMinutes,
  List<Map<String, dynamic>>? comments,
  List<Map<String, dynamic>>? history,
}) => {
  'ticket': ticket ?? ticketItemJson(),
  'description': description,
  'resolutionNote': resolutionNote,
  'resolutionMinutes': resolutionMinutes,
  'comments': comments ?? [commentJson()],
  'history': history ?? [historyJson(null, 'OPEN')],
};

List<Map<String, dynamic>> workloadJson() => [
  {
    'employeeId': 31,
    'staffName': 'Emre Aksoy',
    'activeTickets': 1,
    'highPriorityTickets': 0,
    'openMaintenance': 2,
  },
  {
    'employeeId': 32,
    'staffName': 'Deniz Kurt',
    'activeTickets': 4,
    'highPriorityTickets': 2,
    'openMaintenance': 0,
  },
];
