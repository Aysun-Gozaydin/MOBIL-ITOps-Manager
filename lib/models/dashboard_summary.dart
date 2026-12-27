/// Ana sayfadaki özet sayıları (docs/modules/dashboard.md "Veri modelleri").
/// Eksik alan 0 sayılmaz, hata olur: kullanıcı yanlış bir "0" görmesin.
int _count(Map<String, dynamic> json, String key) => (json[key] as num).toInt();

/// Kullanıcının kendi özeti: `GET /reports/me` (FR-10).
class MySummary {
  const MySummary({
    required this.assets,
    required this.pendingAcknowledgements,
    required this.openTickets,
    required this.totalTickets,
  });

  factory MySummary.fromJson(Map<String, dynamic> json) => MySummary(
    assets: _count(json, 'myAssets'),
    pendingAcknowledgements: _count(json, 'pendingAcknowledgements'),
    openTickets: _count(json, 'myOpenTickets'),
    totalTickets: _count(json, 'myTotalTickets'),
  );

  /// İade edilmemiş zimmetlerim.
  final int assets;

  /// Teslimini henüz onaylamadığım zimmetler ([assets] içindedir).
  final int pendingAcknowledgements;

  /// Açtığım, henüz çözülmemiş talepler.
  final int openTickets;

  /// Açtığım bütün talepler.
  final int totalTickets;

  bool get isEmpty => assets == 0 && totalTickets == 0;
}

/// Kurum özeti: `GET /reports/overview` cevabındaki `summary` nesnesi (FR-11).
class OrgSummary {
  const OrgSummary({
    required this.totalAssets,
    required this.availableAssets,
    required this.assignedAssets,
    required this.maintenanceAssets,
    required this.faultyAssets,
    required this.activeAssignments,
    required this.pendingAcknowledgements,
    required this.openTickets,
    required this.urgentOpenTickets,
    required this.unassignedTickets,
    required this.overdueMaintenance,
    required this.upcomingMaintenance,
    this.openedPerMonth = const [],
  });

  /// Cevabın tamamı: sayılar `summary`, aylık seri `ticketTrend` içindedir. Dıştaki
  /// `openTickets` listedir, sayıyla karıştırılmaz.
  factory OrgSummary.fromOverview(Map<String, dynamic> json) {
    final trend = json['ticketTrend'];
    return OrgSummary.fromJson(
      json['summary'] as Map<String, dynamic>,
      openedPerMonth: [
        if (trend is List)
          for (final month in trend)
            _count(month as Map<String, dynamic>, 'opened'),
      ],
    );
  }

  factory OrgSummary.fromJson(
    Map<String, dynamic> json, {
    List<int> openedPerMonth = const [],
  }) => OrgSummary(
    openedPerMonth: openedPerMonth,
    totalAssets: _count(json, 'totalAssets'),
    availableAssets: _count(json, 'availableAssets'),
    assignedAssets: _count(json, 'assignedAssets'),
    maintenanceAssets: _count(json, 'maintenanceAssets'),
    faultyAssets: _count(json, 'faultyAssets'),
    activeAssignments: _count(json, 'activeAssignments'),
    pendingAcknowledgements: _count(json, 'pendingAcknowledgements'),
    openTickets: _count(json, 'openTickets'),
    urgentOpenTickets: _count(json, 'urgentOpenTickets'),
    unassignedTickets: _count(json, 'unassignedTickets'),
    overdueMaintenance: _count(json, 'overdueMaintenance'),
    upcomingMaintenance: _count(json, 'upcomingMaintenance'),
  );

  /// Emekli cihazlar hariç.
  final int totalAssets;
  final int availableAssets;
  final int assignedAssets;
  final int maintenanceAssets;
  final int faultyAssets;

  /// Kapanmamış zimmetler. Sahibi olan bakımdaki cihazlar da sayıldığı için
  /// [assignedAssets]'ten büyük olabilir.
  final int activeAssignments;

  /// Teslimi henüz onaylanmamış olanlar ([activeAssignments] içindedir).
  final int pendingAcknowledgements;

  final int openTickets;

  /// Önceliği yüksek veya kritik olan açık talepler.
  final int urgentOpenTickets;
  final int unassignedTickets;

  /// Planlanan tarihi geçmiş bakımlar.
  final int overdueMaintenance;

  /// Önümüzdeki 30 günde planlanan bakımlar.
  final int upcomingMaintenance;

  /// Son 6 ayda, ay başına açılan talep (FR-76). Son ay henüz tamamlanmamıştır.
  final List<int> openedPerMonth;

  bool get isEmpty => [
    totalAssets,
    availableAssets,
    assignedAssets,
    maintenanceAssets,
    faultyAssets,
    activeAssignments,
    openTickets,
    urgentOpenTickets,
    unassignedTickets,
    overdueMaintenance,
    upcomingMaintenance,
  ].every((count) => count == 0);
}
