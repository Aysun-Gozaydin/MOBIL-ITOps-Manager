import '../core/formatters.dart';
import 'enums.dart';

/// Bakım listesinin durum süzgeci (FR-37). İlk üçünün backend'de kendi durumu yoktur.
enum MaintenanceStatusFilter {
  open('Açık', scope: 'planlı, süren ve bekleyen'),
  overdue('Geciken', scope: 'planlanan günü geçmiş'),
  upcoming('Yaklaşan', scope: '30 gün içinde'),
  planned('Planlandı', status: MaintenanceStatus.planned),
  inProgress('Devam ediyor', status: MaintenanceStatus.inProgress),
  waiting('Beklemede', status: MaintenanceStatus.waiting),
  completed('Tamamlandı', status: MaintenanceStatus.completed),
  cancelled('İptal edildi', status: MaintenanceStatus.cancelled);

  const MaintenanceStatusFilter(this.label, {this.status, this.scope});

  final String label;
  final MaintenanceStatus? status;

  /// Yalnızca seçim panelinde yazar.
  final String? scope;

  /// Yapılacak işlerde en eski tarih, biten işlerde en yeni tarih üstte.
  bool get oldestFirst => this != completed && this != cancelled;
}

/// Bakım listesinin araması ve süzgeçleri (FR-37).
class MaintenanceFilters {
  const MaintenanceFilters({
    this.query = '',
    this.status,
    this.type,
    this.mine = false,
    this.assetId,
  });

  /// Adresteki `?filter=` ve `?assetId=` değerleri. Cihazın kayıtlarında ve `all` değerinde
  /// durum süzülmez; verilmezse veya tanınmazsa "Açık" (docs "14. Bakımlar").
  /// [query] genel aramadan gelen metindir.
  factory MaintenanceFilters.initial({
    String? name,
    int? assetId,
    String query = '',
  }) => MaintenanceFilters(
    query: query.trim(),
    assetId: assetId,
    status: name == 'all' || (name == null && assetId != null)
        ? null
        : MaintenanceStatusFilter.values.asNameMap()[name] ??
              MaintenanceStatusFilter.open,
  );

  /// Ana sayfadaki "Yaklaşan bakım (30 gün)" sayısının aralığı.
  static const upcomingDays = 30;

  final String query;
  final MaintenanceStatusFilter? status;
  final MaintenanceType? type;

  /// Bana atanan.
  final bool mine;
  final int? assetId;

  bool get isEmpty =>
      query.isEmpty &&
      status == null &&
      type == null &&
      !mine &&
      assetId == null;

  MaintenanceFilters copyWith({
    String? query,
    MaintenanceStatusFilter? Function()? status,
    MaintenanceType? Function()? type,
    bool? mine,
    int? Function()? assetId,
  }) => MaintenanceFilters(
    query: query ?? this.query,
    status: status == null ? this.status : status(),
    type: type == null ? this.type : type(),
    mine: mine ?? this.mine,
    assetId: assetId == null ? this.assetId : assetId(),
  );

  /// Sunucuya giden parametreler; boş süzgeç gönderilmez.
  ///
  /// Backend'de "geciken" parametresi yoktur, durum ve tarihle süzülür. Gün sunucununkidir (UTC);
  /// telefonunki alınsaydı Türkiye'de gece 03.00'e kadar kart ile liste tutmazdı (iş kuralı 10).
  Map<String, dynamic> toQuery(DateTime now) {
    final utc = now.toUtc();
    String day(int offset) =>
        formatApiDate(DateTime(utc.year, utc.month, utc.day + offset));
    final q = query.trim();
    return {
      ...switch (status) {
        null => const {},
        MaintenanceStatusFilter.open => const {'open': true},
        MaintenanceStatusFilter.overdue => {
          'status': MaintenanceStatus.planned.apiValue,
          'to': day(-1),
        },
        MaintenanceStatusFilter.upcoming => {
          'status': MaintenanceStatus.planned.apiValue,
          'from': day(0),
          'to': day(upcomingDays),
        },
        final other => {'status': other.status!.apiValue},
      },
      if (status?.oldestFirst ?? false) 'sort': 'scheduledDate,asc',
      if (q.isNotEmpty) 'q': q,
      'type': ?type?.apiValue,
      if (mine) 'mine': true,
      'assetId': ?assetId,
    };
  }
}
