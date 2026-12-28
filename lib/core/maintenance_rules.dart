import '../models/enums.dart';
import 'permissions.dart';

// Duruma göre izin verilen bakım işlemleri (docs/modules/maintenance.md "İş kuralları").
// Rolün yetkisi `permissions.dart`'tan okunur; son karar backend'indir.

/// Bakımın geçebileceği durumlar (FR-39); ilki birincil işlemdir. Kuralı veritabanı uygular
/// (`fn_maintenance_guard`): başlatılmayan bakım tamamlanamaz, kapanan kayıt hiç değişmez.
List<MaintenanceStatus> nextMaintenanceStatuses(
  UserRole role,
  MaintenanceStatus current,
) {
  if (!can(role, AppAction.maintenanceChangeStatus)) return const [];
  return switch (current) {
    MaintenanceStatus.planned => const [
      MaintenanceStatus.inProgress,
      MaintenanceStatus.cancelled,
    ],
    MaintenanceStatus.inProgress => const [
      MaintenanceStatus.completed,
      MaintenanceStatus.waiting,
      MaintenanceStatus.cancelled,
    ],
    MaintenanceStatus.waiting => const [
      MaintenanceStatus.inProgress,
      MaintenanceStatus.completed,
      MaintenanceStatus.cancelled,
    ],
    MaintenanceStatus.completed || MaintenanceStatus.cancelled => const [],
  };
}

/// Tamamlanan veya iptal edilen bakımın maliyeti ve açıklaması da değişmez (FR-40).
bool canUpdateMaintenance(UserRole role, MaintenanceStatus current) =>
    can(role, AppAction.maintenanceUpdate) &&
    current != MaintenanceStatus.completed &&
    current != MaintenanceStatus.cancelled;

/// Emekli cihaza bakım planlanmaz; backend bunu ancak başlatırken reddeder (karar 2026-12-28).
bool canPlanMaintenance(UserRole role, AssetStatus status) =>
    can(role, AppAction.maintenanceCreate) && status != AssetStatus.retired;

/// Bakım yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 9).
bool canBeAssignedMaintenance(UserRole role) => role == UserRole.itStaff;
