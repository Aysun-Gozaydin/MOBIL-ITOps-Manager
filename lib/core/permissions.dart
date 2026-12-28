// Tek merkezi yetki dosyası (R17).
// Kaynak: docs/06-authentication-authorization.md "Ekran ve işlem bazında yetki tablosu".
// Tablo değişirse önce doküman, sonra bu dosya ve test/core/permissions_test.dart güncellenir.
//
// Son karar her zaman backend'indir. Buradaki kontrol yalnızca kullanıcının yapamayacağı
// işlemi ekranda görmemesi içindir (menü, rota, düğme).
//
// "Kendi" yazan hücrelerde can() yalnızca rolün işlemi yapabildiğini söyler. Kaydın o kullanıcıya
// ait olup olmadığını kontrol eden yardımcılar (örnek: canDeleteComment) ilgili modül adımında eklenir.

import 'dart:math' as math;

import '../models/assignment.dart';
import '../models/enums.dart';
import '../models/ticket.dart';
import '../models/user.dart';

/// Uygulamadaki bütün işlemler. Her değer docs/06 tablosunda bir satıra karşılık gelir.
enum AppAction {
  // Cihazlar
  assetListAll, // GET /assets (FR-13, FR-15)
  assetListOwn, // GET /assets/my (FR-14)
  assetView, // GET /assets/{id}: EMPLOYEE kendi, fiyatsız (FR-16)
  assetCreate, // POST /assets (FR-17)
  assetUpdate, // PUT /assets/{id} (FR-18)
  assetChangeStatus, // PATCH /assets/{id}/status (FR-19)
  assetChangeLocation, // POST /assets/{id}/locations (FR-20)
  assetTimeline, // GET /assets/{id}/timeline (FR-21)
  // Zimmet
  assignmentListAll, // GET /assignments (FR-22)
  assignmentListOwn, // GET /assignments/my (FR-23)
  assignmentView, // GET /assignments/{id}: EMPLOYEE kendi (FR-23)
  assignmentCreate, // POST /assignments (FR-24)
  assignmentAcknowledge, // POST /assignments/{id}/acknowledge: herkes kendi (FR-25)
  assignmentReturn, // POST /assignments/{id}/return (FR-26)
  assignmentTransfer, // POST /assignments/{id}/transfer (FR-27)
  // Destek talepleri
  ticketList, // GET /tickets: EMPLOYEE kendi (FR-28, FR-29)
  ticketView, // GET /tickets/{id}: EMPLOYEE kendi (FR-31)
  ticketCreate, // POST /tickets (FR-30)
  ticketChoosePriority, // Talep açarken öncelik seçmek: EMPLOYEE seçemez (FR-30)
  commentCreate, // POST /tickets/{id}/comments: EMPLOYEE kendi talebine (FR-32)
  commentDelete, // DELETE /tickets/{id}/comments/{cid}: ADMIN herkesinkini, diğerleri kendi yorumunu (FR-33)
  ticketUpdate, // PATCH /tickets/{id}: öncelik / kategori (FR-34)
  ticketAssign, // PATCH /tickets/{id}/assign (FR-35)
  ticketChangeStatus, // PATCH /tickets/{id}/status (FR-36)
  // Bakım
  maintenanceView, // GET /maintenance, /{id} (FR-37)
  maintenanceCreate, // POST /maintenance (FR-38)
  maintenanceChangeStatus, // PATCH /maintenance/{id}/status (FR-39)
  maintenanceUpdate, // PUT /maintenance/{id} (FR-40)
  // Bildirimler (herkes yalnızca kendi bildirimleri)
  notificationList, // GET /notifications, /unread-count (FR-41, FR-42)
  notificationMarkRead, // PATCH /notifications/{id}/read, POST /read-all (FR-43)
  notificationDelete, // DELETE /notifications/{id} (FR-44)
  // Raporlar
  reportOwn, // GET /reports/me (FR-10)
  reportOverview, // GET /reports/overview, /inventory, /tickets, /maintenance (FR-11, FR-46)
  reportCosts, // GET /reports/costs (FR-47)
  // Kullanıcı, rol ve profil
  userView, // GET /users, /{id} (FR-48)
  userCreate, // POST /users (FR-52)
  userChangeStatus, // PATCH /users/{id}/status (FR-49, FR-51)
  userChangeRole, // PATCH /users/{id}/role (FR-50)
  profileView, // GET /auth/me (FR-53)
  profileUpdate, // PUT /auth/me (FR-53)
}

const _everyone = {UserRole.admin, UserRole.itStaff, UserRole.employee};
const _staff = {UserRole.admin, UserRole.itStaff};
const _adminOnly = {UserRole.admin};

/// Bu işlemi hangi roller yapabilir? `switch` bütün değerleri kapsamak zorunda olduğu için
/// yeni bir AppAction eklenip burası unutulursa kod derlenmez.
Set<UserRole> allowedRoles(AppAction action) => switch (action) {
  AppAction.assetListAll => _staff,
  AppAction.assetListOwn => _everyone,
  AppAction.assetView => _everyone,
  AppAction.assetCreate => _staff,
  AppAction.assetUpdate => _staff,
  AppAction.assetChangeStatus => _staff,
  AppAction.assetChangeLocation => _adminOnly,
  AppAction.assetTimeline => _staff,
  AppAction.assignmentListAll => _staff,
  AppAction.assignmentListOwn => _everyone,
  AppAction.assignmentView => _everyone,
  AppAction.assignmentCreate => _staff,
  AppAction.assignmentAcknowledge => _everyone,
  AppAction.assignmentReturn => _staff,
  AppAction.assignmentTransfer => _staff,
  AppAction.ticketList => _everyone,
  AppAction.ticketView => _everyone,
  AppAction.ticketCreate => _everyone,
  AppAction.ticketChoosePriority => _staff,
  AppAction.commentCreate => _everyone,
  AppAction.commentDelete => _everyone,
  AppAction.ticketUpdate => _staff,
  AppAction.ticketAssign => _staff,
  AppAction.ticketChangeStatus => _staff,
  AppAction.maintenanceView => _staff,
  AppAction.maintenanceCreate => _staff,
  AppAction.maintenanceChangeStatus => _staff,
  AppAction.maintenanceUpdate => _staff,
  AppAction.notificationList => _everyone,
  AppAction.notificationMarkRead => _everyone,
  AppAction.notificationDelete => _everyone,
  AppAction.reportOwn => _everyone,
  AppAction.reportOverview => _staff,
  AppAction.reportCosts => _adminOnly,
  AppAction.userView => _staff,
  AppAction.userCreate => _adminOnly,
  AppAction.userChangeStatus => _adminOnly,
  AppAction.userChangeRole => _adminOnly,
  AppAction.profileView => _everyone,
  AppAction.profileUpdate => _everyone,
};

/// Rol bu işlemi yapabilir mi? Ekranlarda `role == ...` yazılmaz, bu fonksiyon kullanılır.
bool can(UserRole role, AppAction action) =>
    allowedRoles(action).contains(role);

/// Bölümün alt adresinin gerektirdiği işlem (docs/03 "Tek merkezi yetki dosyası").
/// Null: ayrı bir yetki gerekmez, bölümün kendi yetkisi yeterlidir.
AppAction? actionForPath(String location) {
  if (location == '/assets/new') return AppAction.assetCreate;
  if (location == '/assets/scan') return AppAction.assetView;
  if (RegExp(r'^/assets/\d+/edit$').hasMatch(location)) {
    return AppAction.assetUpdate;
  }
  if (RegExp(r'^/assets/\d+$').hasMatch(location)) return AppAction.assetView;
  if (location == '/assignments/new') return AppAction.assignmentCreate;
  if (RegExp(r'^/assignments/\d+/return$').hasMatch(location)) {
    return AppAction.assignmentReturn;
  }
  if (RegExp(r'^/assignments/\d+/transfer$').hasMatch(location)) {
    return AppAction.assignmentTransfer;
  }
  if (RegExp(r'^/assignments/\d+$').hasMatch(location)) {
    return AppAction.assignmentView;
  }
  if (location == '/tickets/new') return AppAction.ticketCreate;
  if (RegExp(r'^/tickets/\d+$').hasMatch(location)) return AppAction.ticketView;
  return null;
}

/// Cihazın fiyat, fatura ve maliyet bilgisini görebilir mi? Backend bu alanları EMPLOYEE'ye boş
/// gönderir; bütün cihazları görebilen roller bunları da görür (FR-16).
bool canSeeAssetCosts(UserRole role) => can(role, AppAction.assetListAll);

/// Elle seçilebilen yeni durumlar (FR-19). "Zimmetli" ve "Bakımda"yı yalnızca sistem atar.
List<AssetStatus> selectableStatuses(UserRole role, AssetStatus current) {
  if (!can(role, AppAction.assetChangeStatus)) return const [];
  return switch (current) {
    AssetStatus.available => const [AssetStatus.faulty, AssetStatus.retired],
    AssetStatus.faulty => const [AssetStatus.available, AssetStatus.retired],
    _ => const [],
  };
}

/// Durum elle değiştirilemiyorsa nedeni; değiştirilebiliyorsa null.
String? statusLockReason(AssetStatus current) => switch (current) {
  AssetStatus.assigned => 'Zimmetli cihazın durumu, iade alınınca değişir',
  AssetStatus.inMaintenance => 'Durum, bakım kaydı kapatılınca değişir',
  AssetStatus.retired => 'Emekli cihazın durumu değiştirilemez',
  AssetStatus.available || AssetStatus.faulty => null,
};

/// Teslimi yalnızca cihazı alan kişi onaylar; ADMIN başkasının yerine onaylayamaz (FR-25).
bool canAcknowledge(User user, Assignment assignment) =>
    assignment.state == AssignmentState.pending &&
    can(user.role, AppAction.assignmentAcknowledge) &&
    assignment.employeeId == user.employeeId;

/// Aktif zimmet her durumda iade alınabilir; cihaz bakımda olsa bile (FR-26).
bool canReturn(UserRole role, Assignment assignment) =>
    assignment.state.isActive && can(role, AppAction.assignmentReturn);

/// Devir yalnızca cihaz "Zimmetli" iken olur. Bakımdaki cihazın da sahibi olabilir ama backend
/// devrini reddeder (FR-27, iş kuralı 5).
bool canTransfer(UserRole role, Assignment assignment) =>
    assignment.state.isActive &&
    assignment.assetStatus == AssetStatus.assigned &&
    can(role, AppAction.assignmentTransfer);

/// Aktif zimmetteki cihaz devredilemiyorsa nedeni; devredilebiliyorsa null (iş kuralı 5).
String? transferLockReason(Assignment assignment) => !assignment.state.isActive
    ? null
    : switch (assignment.assetStatus) {
        AssetStatus.assigned => null,
        AssetStatus.inMaintenance => 'Bakımdaki cihaz devredilemez',
        AssetStatus.faulty => 'Arızalı cihaz devredilemez',
        AssetStatus.available ||
        AssetStatus.retired => 'Bu cihaz şu anda devredilemez',
      };

/// Yalnızca müsait ve ortak kullanımda olmayan cihaz kişiye zimmetlenir (FR-24, iş kuralı 2).
/// [departmentId] doluysa cihaz departmanın ortak cihazıdır.
bool canAssignAsset(UserRole role, AssetStatus status, int? departmentId) =>
    status == AssetStatus.available &&
    departmentId == null &&
    can(role, AppAction.assignmentCreate);

/// Talebin geçebileceği durumlar (FR-36). Kuralı veritabanı uygular (`fn_tickets_guard`);
/// çözülen talep yeniden işleme alınmaz, kapanan talep hiç değişmez.
List<TicketStatus> nextTicketStatuses(UserRole role, TicketStatus current) {
  if (!can(role, AppAction.ticketChangeStatus)) return const [];
  return switch (current) {
    TicketStatus.open => const [TicketStatus.inProgress, TicketStatus.closed],
    TicketStatus.inProgress => const [
      TicketStatus.waiting,
      TicketStatus.resolved,
      TicketStatus.closed,
    ],
    TicketStatus.waiting => const [
      TicketStatus.inProgress,
      TicketStatus.closed,
    ],
    TicketStatus.resolved => const [TicketStatus.closed],
    TicketStatus.closed => const [],
  };
}

/// Talep yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 4 ve 6).
bool canBeAssignedTickets(UserRole role) => role == UserRole.itStaff;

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

/// Yorumu yazan veya ADMIN siler; kapalı talepte kimse silemez (FR-33).
bool canDeleteComment(User user, TicketComment comment, TicketStatus status) =>
    status != TicketStatus.closed &&
    can(user.role, AppAction.commentDelete) &&
    (user.role == UserRole.admin || comment.authorId == user.employeeId);

/// Çözüm ve kapanış notunun en fazla uzunluğu (backend `TicketStatusRequest`).
const maxTicketNote = 900;

/// Backend kapanış notunu çözüm notunun sonuna ekler ve birleşimi 1000 karakterde sessizce keser.
/// Sınır kalan yere göre konur ki yazılan kaybolmasın (iş kuralı 3).
int closingNoteLimit(String? resolutionNote) {
  if (resolutionNote == null) return maxTicketNote;
  const joined = 1000;
  const separator = '\n— Kapanış notu: ';
  return math.max(
    0,
    math.min(maxTicketNote, joined - resolutionNote.length - separator.length),
  );
}

/// Menüdeki bölümler (docs/modules/dashboard.md "Yetkilendirme").
/// Adı, ikonu ve rotası `app_menu.dart` içindedir; burada yalnızca yetkisi durur.
enum AppSection {
  home,
  assets,
  tickets,
  notifications,
  more,
  assignments,
  maintenance,
  reports,
  users,
  profile,
  settings,
  help,
  about,
}

/// Bölümü açmak için gereken işlem. Null: oturum açık olması yeterli.
AppAction? requiredAction(AppSection section) => switch (section) {
  AppSection.home => AppAction.reportOwn,
  AppSection.assets => AppAction.assetListOwn,
  AppSection.tickets => AppAction.ticketList,
  AppSection.notifications => AppAction.notificationList,
  AppSection.more => null,
  AppSection.assignments => AppAction.assignmentListOwn,
  AppSection.maintenance => AppAction.maintenanceView,
  AppSection.reports => AppAction.reportOverview,
  AppSection.users => AppAction.userView,
  AppSection.profile => AppAction.profileView,
  AppSection.settings => null,
  AppSection.help => null,
  AppSection.about => null,
};

/// Rol bu bölümü açabilir mi? Menü ve rota koruması aynı fonksiyonu kullanır (FR-09, R13).
bool canOpen(UserRole role, AppSection section) {
  final action = requiredAction(section);
  return action == null || can(role, action);
}

/// Alt menüdeki sekmeler, sırasıyla.
const tabSections = [
  AppSection.home,
  AppSection.assets,
  AppSection.tickets,
  AppSection.notifications,
  AppSection.more,
];

/// "Diğer" sayfasındaki satırlar, sırasıyla.
const moreSections = [
  AppSection.assignments,
  AppSection.maintenance,
  AppSection.reports,
  AppSection.users,
  AppSection.profile,
  AppSection.settings,
  AppSection.help,
  AppSection.about,
];

List<AppSection> bottomMenuFor(UserRole role) => [
  for (final section in tabSections)
    if (canOpen(role, section)) section,
];

List<AppSection> moreMenuFor(UserRole role) => [
  for (final section in moreSections)
    if (canOpen(role, section)) section,
];
