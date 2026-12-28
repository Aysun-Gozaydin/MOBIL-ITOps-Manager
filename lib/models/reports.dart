import 'enums.dart';

// Rapor cevapları (docs/modules/reporting.md "Veri modelleri"). Backend `Map` döndürür; eksik sayı
// 0 sayılmaz, hata olur. Toplam ve gruplamalar yalnızca cevaptaki satırlardan hesaplanır.

int _count(Map<String, dynamic> json, String key) => (json[key] as num).toInt();

List<T> _rows<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> row) read,
) => [for (final row in json[key] as List) read(row as Map<String, dynamic>)];

int _sum<T>(Iterable<T> rows, int Function(T row) value) =>
    rows.fold(0, (total, row) => total + value(row));

/// Birimin kişisel (zimmetli) ve ortak cihazları.
typedef DepartmentAssets = ({String name, int personal, int shared});

/// `GET /reports/inventory` (FR-46).
class InventoryReport {
  const InventoryReport({
    required this.statuses,
    required this.categories,
    required this.departments,
    required this.unassigned,
  });

  factory InventoryReport.fromJson(Map<String, dynamic> json) {
    final personal = <String, int>{};
    final shared = <String, int>{};
    var unassigned = 0;
    for (final (:name, :usage, :count) in _rows(
      json,
      'departmentDistribution',
      (row) => (
        name: row['departmentName'] as String,
        usage: row['usageType'] as String,
        count: _count(row, 'assetCount'),
      ),
    )) {
      switch (usage) {
        case 'PERSONAL':
          personal[name] = count;
        case 'SHARED':
          shared[name] = count;
        case 'UNASSIGNED':
          unassigned += count;
        default:
          throw FormatException('Bilinmeyen kullanım türü: $usage');
      }
    }
    int total(DepartmentAssets d) => d.personal + d.shared;
    return InventoryReport(
      statuses: _rows(
        json,
        'assetStatus',
        (row) => (
          status: enumFromApi(AssetStatus.values, row['status']),
          count: _count(row, 'count'),
        ),
      ),
      categories: _rows(
        json,
        'categories',
        (row) => (name: row['category'] as String, count: _count(row, 'count')),
      ),
      departments:
          [
            for (final name in {...personal.keys, ...shared.keys})
              (
                name: name,
                personal: personal[name] ?? 0,
                shared: shared[name] ?? 0,
              ),
          ]..sort((a, b) {
            final byTotal = total(b).compareTo(total(a));
            return byTotal != 0 ? byTotal : a.name.compareTo(b.name);
          }),
      unassigned: unassigned,
    );
  }

  /// Emekliler dahil.
  final List<({AssetStatus status, int count})> statuses;

  /// Emekliler hariç.
  final List<({String name, int count})> categories;

  /// Çok cihazı olan birim önce.
  final List<DepartmentAssets> departments;

  /// Kimseye ve hiçbir birime verilmemiş cihazlar.
  final int unassigned;

  int get total => _sum(statuses, (s) => s.count);

  /// Cevap yalnızca cihazı olan durumları içerir; olmayan durum gerçekten 0'dır.
  int countOf(AssetStatus status) =>
      _sum(statuses.where((s) => s.status == status), (s) => s.count);
}

/// Bir ayda açılan ve çözülen talepler. [month] ayın ilk günüdür.
typedef MonthlyTickets = ({DateTime month, int opened, int resolved});

typedef CategoryTickets = ({
  TicketCategory category,
  int total,
  int open,
  int resolved,

  /// Saat; hiç çözülen yoksa null.
  num? averageHours,
});

/// `GET /reports/tickets` (FR-46).
class TicketReport {
  const TicketReport({required this.trend, required this.categories});

  factory TicketReport.fromJson(Map<String, dynamic> json) => TicketReport(
    trend: _rows(
      json,
      'trend',
      (row) => (
        month: DateTime.parse('${row['month'] as String}-01'),
        opened: _count(row, 'opened'),
        resolved: _count(row, 'resolved'),
      ),
    ),
    categories: _rows(
      json,
      'byCategory',
      (row) => (
        category: enumFromApi(TicketCategory.values, row['category']),
        total: _count(row, 'total'),
        open: _count(row, 'open'),
        resolved: _count(row, 'resolved'),
        averageHours: row['avgResolutionHours'] as num?,
      ),
    ),
  );

  /// Son 6 ay, eskiden yeniye. Son ay henüz bitmemiştir.
  final List<MonthlyTickets> trend;
  final List<CategoryTickets> categories;

  int get total => _sum(categories, (c) => c.total);
  int get open => _sum(categories, (c) => c.open);
}

/// `GET /reports/maintenance` (FR-46). Backend satırları gönderir, sayım burada yapılır.
class MaintenanceReport {
  const MaintenanceReport({
    required this.openCount,
    required this.overdue,
    required this.upcoming,
    required this.planned,
    required this.inProgress,
    required this.waiting,
    required this.dueWithoutPlan,
    required this.dueWithPlan,
    required this.notDue,
  });

  factory MaintenanceReport.fromJson(Map<String, dynamic> json) {
    final schedule = _rows(
      json,
      'schedule',
      (row) => (
        status: enumFromApi(MaintenanceStatus.values, row['status']),
        isOverdue: row['overdue'] as bool,
        daysUntil: _count(row, 'daysUntil'),
      ),
    );
    final due = _rows(
      json,
      'due',
      (row) => (
        // Bugün dolan süre henüz geçmemiştir (iş kuralı 5).
        isDue: _count(row, 'daysOverdue') > 0,
        hasPlan: row['hasPendingPlan'] as bool,
      ),
    );
    int count(MaintenanceStatus status) =>
        schedule.where((m) => m.status == status && !m.isOverdue).length;
    return MaintenanceReport(
      openCount: schedule.length,
      overdue: schedule.where((m) => m.isOverdue).length,
      // Ana sayfadaki "Yaklaşan" kartıyla aynı tanım (`ReportQueryRepository.summary`).
      upcoming: schedule
          .where(
            (m) =>
                m.status == MaintenanceStatus.planned &&
                m.daysUntil >= 0 &&
                m.daysUntil <= 30,
          )
          .length,
      planned: count(MaintenanceStatus.planned),
      inProgress: count(MaintenanceStatus.inProgress),
      waiting: count(MaintenanceStatus.waiting),
      dueWithoutPlan: due.where((d) => d.isDue && !d.hasPlan).length,
      dueWithPlan: due.where((d) => d.isDue && d.hasPlan).length,
      notDue: due.where((d) => !d.isDue).length,
    );
  }

  /// Backend'in gönderdiği en fazla açık bakım satırı (iş kuralı 6).
  static const maxScheduleRows = 100;

  final int openCount;

  /// Tarihi geçmiş planlar; [planned] bunları saymaz.
  final int overdue;

  /// Önümüzdeki 30 günün planları; [planned] bunları da sayar.
  final int upcoming;
  final int planned;
  final int inProgress;
  final int waiting;

  /// Kategorisinin bakım aralığı dolmuş cihazlar.
  final int dueWithoutPlan;
  final int dueWithPlan;
  final int notDue;

  bool get isTruncated => openCount >= maxScheduleRows;
}

typedef CategoryCost = ({String name, num purchaseValue, num maintenanceCost});

typedef AssetCost = ({int assetId, String tag, String name, num cost});

/// `GET /reports/costs`; yalnızca ADMIN (FR-47).
class CostReport {
  const CostReport({required this.categories, required this.topAssets});

  factory CostReport.fromJson(Map<String, dynamic> json) => CostReport(
    categories: _rows(
      json,
      'byCategory',
      (row) => (
        name: row['category'] as String,
        purchaseValue: row['purchaseValue'] as num,
        maintenanceCost: row['maintenanceCost'] as num,
      ),
    )..sort((a, b) => b.maintenanceCost.compareTo(a.maintenanceCost)),
    topAssets: _rows(
      json,
      'topMaintenanceCost',
      (row) => (
        assetId: _count(row, 'assetId'),
        tag: row['assetTag'] as String,
        name: '${row['brand']} ${row['model']}',
        cost: row['maintenanceCost'] as num,
      ),
    ),
  );

  /// Bakım maliyeti yüksek olan önce.
  final List<CategoryCost> categories;
  final List<AssetCost> topAssets;

  num get totalMaintenanceCost =>
      categories.fold(0, (total, c) => total + c.maintenanceCost);
  num get totalPurchaseValue =>
      categories.fold(0, (total, c) => total + c.purchaseValue);
}
