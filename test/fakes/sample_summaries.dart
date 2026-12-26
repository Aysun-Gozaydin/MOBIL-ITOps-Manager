/// Backend cevap biçiminde örnekler (alan adları `ReportQueryRepository`'den).
Map<String, dynamic> mySummaryJson({
  int assets = 3,
  int pending = 2,
  int open = 1,
  int total = 5,
}) => {
  'myAssets': assets,
  'pendingAcknowledgements': pending,
  'myOpenTickets': open,
  'myTotalTickets': total,
  'assignedOpenTickets': 0,
  'assignedMaintenance': 0,
  'unreadNotifications': 4,
};

/// Bütün sayılar birbirinden farklıdır: yanlış alana bağlanan kart testte görünür.
Map<String, dynamic> orgSummaryJson() => {
  'totalAssets': 100,
  'availableAssets': 31,
  'assignedAssets': 52,
  'maintenanceAssets': 11,
  'faultyAssets': 6,
  'retiredAssets': 9,
  'activeAssignments': 53,
  'pendingAcknowledgements': 8,
  'openTickets': 24,
  'urgentOpenTickets': 7,
  'unassignedTickets': 5,
  'warrantyExpiring': 12,
  'warrantyExpired': 13,
  'overdueMaintenance': 2,
  'upcomingMaintenance': 14,
  'openFaults': 3,
  'repeatedFaultAssets': 1,
};

/// `GET /reports/overview` cevabının okunan kısmı. Dıştaki `openTickets` listedir.
Map<String, dynamic> overviewJson({
  List<int> opened = const [6, 9, 7, 12, 10, 4],
}) => {
  'summary': orgSummaryJson(),
  'openTickets': [
    {'ticketId': 1},
  ],
  'ticketTrend': [
    for (final (i, count) in opened.indexed)
      {
        'month': '2026-${'${7 + i}'.padLeft(2, '0')}',
        'opened': count,
        'resolved': 3,
      },
  ],
};
