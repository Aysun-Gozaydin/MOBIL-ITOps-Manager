import '../models/enums.dart';
import '../models/user.dart';
import 'permissions.dart';

// Hesap durumuna göre izin verilen işlemler (docs/modules/user-role-management.md "İş kuralları").
// Rolün yetkisi `permissions.dart`'tan okunur; son karar backend'indir.

/// Hesabın ekrandaki durumu. Backend'de üç durum vardır: hiç onaylanmamış kapalı hesap, reddedilmiş
/// başvurudur (`UserService.changeStatus`).
enum AccountState {
  pending('Onay bekliyor'),
  active('Aktif'),
  disabled('Kapalı'),
  rejected('Reddedildi');

  const AccountState(this.label);

  final String label;

  static AccountState of(User user) => switch (user.accountStatus) {
    AccountStatus.pending => pending,
    AccountStatus.active => active,
    AccountStatus.disabled => user.approvedAt == null ? rejected : disabled,
  };
}

enum UserOperation { approve, reject, changeRole, disable, enable }

/// [actor]'ün [target] hesabında yapabilecekleri; ilki birincil işlemdir (FR-49, FR-50, FR-51).
/// Boşsa nedeni [userLockReason] söyler.
List<UserOperation> userOperations({
  required User actor,
  required User target,
  required bool isEmployeeActive,
}) {
  if (!can(actor.role, AppAction.userChangeStatus) ||
      userLockReason(
            actor: actor,
            target: target,
            isEmployeeActive: isEmployeeActive,
          ) !=
          null) {
    return const [];
  }
  return switch (AccountState.of(target)) {
    AccountState.pending => const [UserOperation.approve, UserOperation.reject],
    // Rol yalnızca aktif hesapta değişir: önce onay, sonra yetki (iş kuralı 7).
    AccountState.active => const [
      UserOperation.changeRole,
      UserOperation.disable,
    ],
    AccountState.disabled ||
    AccountState.rejected => const [UserOperation.enable],
  };
}

/// Yöneticinin bu hesapta neden işlem yapamadığı; yapabiliyorsa null.
String? userLockReason({
  required User actor,
  required User target,
  required bool isEmployeeActive,
}) {
  // Backend, başka aktif yönetici varsa buna izin verir. Yanlış bir dokunuş kişiyi uygulamadan
  // çıkaracağı için mobil sunmaz (karar 2026-12-28).
  if (actor.id == target.id) {
    return 'Kendi rolünüzü ve hesabınızı değiştiremezsiniz';
  }
  if (!isEmployeeActive && target.accountStatus != AccountStatus.active) {
    return 'Çalışan kaydı pasif olduğu için hesap açılamaz';
  }
  return null;
}

/// Rol seçim panelindeki kısa tanım.
String roleSummary(UserRole role) => switch (role) {
  UserRole.admin => 'Bütün hesapları, kayıtları ve maliyetleri yönetir',
  UserRole.itStaff => 'Cihaz, zimmet, talep ve bakım işlemlerini yapar',
  UserRole.employee => 'Kendi cihazlarını ve taleplerini görür',
};
