/// Backend cevap biçiminde rapor örnekleri (`ReportQueryRepository` sütunlarının camelCase hali).
/// Okunmayan alanlar da vardır; gerçek cevapta da gelirler.
Map<String, dynamic> inventoryReportJson() => {
  'assetStatus': [
    for (final (status, count) in const [
      ('ASSIGNED', 62),
      ('AVAILABLE', 60),
      ('RETIRED', 13),
      ('FAULTY', 9),
      ('IN_MAINTENANCE', 7),
    ])
      {'status': status, 'count': count},
  ],
  'categories': [
    for (final (name, count) in const [
      ('Dizüstü Bilgisayar', 55),
      ('Monitör', 38),
      ('Yazıcı', 19),
      ('Ağ Cihazı', 14),
      ('Masaüstü Bilgisayar', 9),
      ('Aksesuar', 3),
      ('Sunucu', 0),
    ])
      {'category': name, 'count': count},
  ],
  'departmentDistribution': [
    for (final (name, usage, count) in const [
      ('Atanmamış', 'UNASSIGNED', 44),
      ('Bilgi İşlem', 'PERSONAL', 1),
      ('Bilgi İşlem', 'SHARED', 14),
      ('İnsan Kaynakları', 'PERSONAL', 21),
      ('Muhasebe', 'PERSONAL', 30),
      ('Muhasebe', 'SHARED', 28),
    ])
      {'departmentName': name, 'usageType': usage, 'assetCount': count},
  ],
  'warranty': [
    {'assetId': 1},
  ],
};

Map<String, dynamic> ticketReportJson() => {
  'byCategory': [
    for (final (category, total, open, resolved, hours) in const [
      ('HARDWARE', 66, 12, 54, 30.5),
      ('SOFTWARE', 51, 8, 43, 21.0),
      ('NETWORK', 21, 4, 17, 9.4),
      ('OTHER', 2, 2, 0, null),
    ])
      {
        'category': category,
        'total': total,
        'open': open,
        'resolved': resolved,
        'avgResolutionHours': hours,
      },
  ],
  'trend': [
    for (final (month, opened, resolved) in const [
      ('2026-07', 24, 20),
      ('2026-08', 31, 27),
      ('2026-09', 18, 22),
      ('2026-10', 27, 25),
      ('2026-11', 19, 0),
      ('2026-12', 21, 9),
    ])
      {'month': month, 'opened': opened, 'resolved': resolved},
  ],
  'workload': <Object>[],
  'open': <Object>[],
};

Map<String, dynamic> maintenanceReportJson({
  int overdue = 9,
  int planned = 10,
}) => {
  'schedule': [
    for (final (status, isOverdue, count) in [
      ('PLANNED', true, overdue),
      ('PLANNED', false, planned),
      ('IN_PROGRESS', false, 4),
      ('WAITING', false, 3),
    ])
      for (var i = 0; i < count; i++)
        {
          'maintenanceId': i,
          'status': status,
          'overdue': isOverdue,
          // Planların sekizi 30 gün içinde (biri bugün, biri 30. gün).
          'daysUntil': isOverdue
              ? -3
              : const [0, 30, 5, 5, 5, 5, 5, 5].elementAtOrNull(i) ?? 31,
        },
  ],
  'due': [
    for (final (days, hasPlan, count) in const [
      (12, false, 37),
      (1, true, 18),
      (0, false, 2),
      (-40, true, 50),
    ])
      for (var i = 0; i < count; i++)
        {'assetId': i, 'daysOverdue': days, 'hasPendingPlan': hasPlan},
  ],
  'repeatedFaults': <Object>[],
};

Map<String, dynamic> costReportJson() => {
  'byCategory': [
    for (final (name, value, cost) in const [
      ('Dizüstü Bilgisayar', 2450000.0, 12300.5),
      ('Yazıcı', 310000, 28700),
      ('Aksesuar', 8500, 0),
    ])
      {
        'category': name,
        'assetCount': 5,
        'purchaseValue': value,
        'maintenanceCost': cost,
      },
  ],
  'topMaintenanceCost': [
    for (final (id, tag, brand, model, cost) in const [
      (1, 'YZ-0018', 'HP', 'LaserJet M404', 20450),
      (2, 'PC-0007', 'Dell', 'Latitude 5440', 4100.25),
    ])
      {
        'assetId': id,
        'assetTag': tag,
        'brand': brand,
        'model': model,
        'purchasePrice': 1000,
        'maintenanceCost': cost,
      },
  ],
  'departmentAssetValue': <Object>[],
};
