import 'enums.dart';

// Destek talebi modelleri (docs/modules/tickets.md "Veri modelleri", backend `TicketDtos`).
// Zorunlu alan eksikse hata olur; varsayılan değer uydurulmaz.

int _int(Object? value) => (value as num).toInt();

int? _optionalInt(Object? value) => (value as num?)?.toInt();

DateTime _date(Object? value) => DateTime.parse(value as String);

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) fromJson) => [
  for (final item in value as List<dynamic>)
    fromJson(item as Map<String, dynamic>),
];

/// Liste satırı ve detayın üst bilgisi: `GET /tickets` (FR-28).
class TicketItem {
  const TicketItem({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    required this.priority,
    required this.status,
    required this.requesterId,
    required this.requesterName,
    required this.requesterDepartment,
    required this.createdAt,
    required this.updatedAt,
    required this.ageHours,
    this.assigneeId,
    this.assigneeName,
    this.assetId,
    this.assetTag,
    this.resolvedAt,
  });

  factory TicketItem.fromJson(Map<String, dynamic> json) => TicketItem(
    id: _int(json['ticketId']),
    title: json['title'] as String,
    type: enumFromApi(TicketType.values, json['ticketType']),
    category: enumFromApi(TicketCategory.values, json['category']),
    priority: enumFromApi(TicketPriority.values, json['priority']),
    status: enumFromApi(TicketStatus.values, json['status']),
    requesterId: _int(json['requesterId']),
    requesterName: json['requesterName'] as String,
    requesterDepartment: json['requesterDepartment'] as String,
    assigneeId: _optionalInt(json['assignedToId']),
    assigneeName: json['assigneeName'] as String?,
    assetId: _optionalInt(json['assetId']),
    assetTag: json['assetTag'] as String?,
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
    resolvedAt: json['resolvedAt'] == null ? null : _date(json['resolvedAt']),
    ageHours: _int(json['ageHours']),
  );

  /// Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar.
  Map<String, dynamic> toCacheJson() => {
    'ticketId': id,
    'title': title,
    'ticketType': type.apiValue,
    'category': category.apiValue,
    'priority': priority.apiValue,
    'status': status.apiValue,
    'requesterId': requesterId,
    'requesterName': requesterName,
    'requesterDepartment': requesterDepartment,
    'assigneeName': assigneeName,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'resolvedAt': resolvedAt?.toIso8601String(),
    'ageHours': ageHours,
  };

  final int id;
  final String title;
  final TicketType type;
  final TicketCategory category;
  final TicketPriority priority;
  final TicketStatus status;

  /// Talebi açan çalışan.
  final int requesterId;
  final String requesterName;
  final String requesterDepartment;

  /// Talebin atandığı BT personelinin çalışan numarası.
  final int? assigneeId;
  final String? assigneeName;
  final int? assetId;
  final String? assetTag;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Çözülme zamanı; çözülmeden kapatıldıysa kapanma zamanı.
  final DateTime? resolvedAt;

  /// Açılıştan çözüme, çözülmediyse şimdiye kadar geçen saat.
  final int ageHours;

  /// "3 gündür açık", "5 saatte çözüldü". Kapalı talep çözülmeden de kapatılmış olabilir.
  String get ageText {
    final isDays = ageHours >= 24;
    final amount = isDays ? ageHours ~/ 24 : ageHours;
    if (resolvedAt == null) {
      if (ageHours < 1) return 'Az önce açıldı';
      return '$amount ${isDays ? 'gündür' : 'saattir'} açık';
    }
    final result = status == TicketStatus.closed ? 'sonuçlandı' : 'çözüldü';
    if (ageHours < 1) return '1 saatten kısa sürede $result';
    return '$amount ${isDays ? 'günde' : 'saatte'} $result';
  }
}

/// Yorum (FR-32). Düzenlenmez, yalnızca eklenir veya silinir.
class TicketComment {
  const TicketComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.body,
    required this.createdAt,
    this.authorRole,
  });

  factory TicketComment.fromJson(Map<String, dynamic> json) => TicketComment(
    id: _int(json['commentId']),
    authorId: _int(json['authorId']),
    authorName: json['authorName'] as String,
    authorRole: json['authorRole'] == null
        ? null
        : UserRole.fromApi(json['authorRole'] as String),
    body: json['body'] as String,
    createdAt: _date(json['createdAt']),
  );

  final int id;

  /// Yazanın **çalışan** numarası; kullanıcı numarası değildir (iş kuralı 10).
  final int authorId;
  final String authorName;

  /// Yazanın hesabı yoksa boştur.
  final UserRole? authorRole;
  final String body;
  final DateTime createdAt;
}

/// Durum geçmişinin bir satırı; veritabanı yazar (FR-31).
class TicketHistoryItem {
  const TicketHistoryItem({
    required this.newStatus,
    required this.changedByName,
    required this.changedAt,
    this.oldStatus,
  });

  factory TicketHistoryItem.fromJson(Map<String, dynamic> json) =>
      TicketHistoryItem(
        oldStatus: json['oldStatus'] == null
            ? null
            : enumFromApi(TicketStatus.values, json['oldStatus']),
        newStatus: enumFromApi(TicketStatus.values, json['newStatus']),
        changedByName: json['changedByName'] as String,
        changedAt: _date(json['changedAt']),
      );

  /// İlk kayıtta boştur: talep açıldı.
  final TicketStatus? oldStatus;
  final TicketStatus newStatus;
  final String changedByName;
  final DateTime changedAt;

  String get title => oldStatus == null
      ? 'Talep açıldı'
      : '${oldStatus!.label} → ${newStatus.label}';
}

/// Talep detayı: `GET /tickets/{id}`; bütün işlemler de bunu döner (FR-31).
class TicketDetail {
  const TicketDetail({
    required this.ticket,
    required this.comments,
    required this.history,
    this.description,
    this.resolutionNote,
    this.resolutionMinutes,
  });

  factory TicketDetail.fromJson(Map<String, dynamic> json) => TicketDetail(
    ticket: TicketItem.fromJson(json['ticket'] as Map<String, dynamic>),
    description: json['description'] as String?,
    resolutionNote: json['resolutionNote'] as String?,
    resolutionMinutes: _optionalInt(json['resolutionMinutes']),
    comments: _list(json['comments'], TicketComment.fromJson),
    history: _list(json['history'], TicketHistoryItem.fromJson),
  );

  final TicketItem ticket;
  final String? description;

  /// Çözüm notu; kapanınca backend kapanış notunu sonuna ekler (iş kuralı 3).
  final String? resolutionNote;
  final int? resolutionMinutes;

  /// Eskiden yeniye.
  final List<TicketComment> comments;

  /// Eskiden yeniye.
  final List<TicketHistoryItem> history;
}

/// Atanabilecek BT personeli ve iş yükü, en az yüklü önce (FR-35).
class StaffWorkload {
  const StaffWorkload({
    required this.employeeId,
    required this.name,
    required this.activeTickets,
    required this.urgentTickets,
    required this.openMaintenance,
  });

  factory StaffWorkload.fromJson(Map<String, dynamic> json) => StaffWorkload(
    employeeId: _int(json['employeeId']),
    name: json['staffName'] as String,
    activeTickets: _int(json['activeTickets']),
    urgentTickets: _int(json['highPriorityTickets']),
    openMaintenance: _int(json['openMaintenance']),
  );

  final int employeeId;
  final String name;

  /// Yalnızca işlemde ve beklemede olanlar; atanmış ama başlanmamış talep sayılmaz.
  final int activeTickets;
  final int urgentTickets;

  /// Devam eden ve bekleyen bakımlar; planlanmış olan sayılmaz (`v_it_staff_workload`).
  final int openMaintenance;
}

/// Yeni talep formunun gönderdiği alanlar (FR-30).
class TicketInput {
  const TicketInput({
    required this.title,
    required this.type,
    required this.category,
    this.description = '',
    this.priority,
    this.assetId,
  });

  final String title;
  final String description;
  final TicketType type;
  final TicketCategory category;

  /// EMPLOYEE'de null: alan hiç gönderilmez, yoksa backend 403 döner (iş kuralı 11).
  final TicketPriority? priority;
  final int? assetId;

  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'description': description.trim().isEmpty ? null : description.trim(),
    'ticketType': type.apiValue,
    'category': category.apiValue,
    'priority': ?priority?.apiValue,
    'assetId': assetId,
  };
}
