import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../models/assignment.dart';
import '../models/enums.dart';
import '../models/maintenance_filters.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/about/about_screen.dart';
import '../screens/assets/asset_detail_screen.dart';
import '../screens/assets/asset_form_screen.dart';
import '../screens/assets/asset_list_screen.dart';
import '../screens/assets/asset_scan_screen.dart';
import '../screens/assignments/assignment_detail_screen.dart';
import '../screens/assignments/assignment_form_screen.dart';
import '../screens/assignments/assignment_list_screen.dart';
import '../screens/audit/audit_list_screen.dart';
import '../screens/auth/change_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/categories/category_form_screen.dart';
import '../screens/categories/category_list_screen.dart';
import '../screens/departments/department_form_screen.dart';
import '../screens/departments/department_list_screen.dart';
import '../screens/help/help_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/intro/intro_screen.dart';
import '../screens/maintenance/maintenance_detail_screen.dart';
import '../screens/maintenance/maintenance_form_screen.dart';
import '../screens/maintenance/maintenance_list_screen.dart';
import '../screens/more/more_screen.dart';
import '../screens/notifications/notification_list_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/startup/startup_screen.dart';
import '../screens/tickets/ticket_detail_screen.dart';
import '../screens/tickets/ticket_form_screen.dart';
import '../screens/tickets/ticket_list_screen.dart';
import '../screens/users/user_detail_screen.dart';
import '../screens/users/user_form_screen.dart';
import '../screens/users/user_list_screen.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/status_chip.dart';
import 'app_menu.dart';
import 'permissions.dart';

/// Menü dışındaki rota adresleri (docs/05 "Ekran listesi"). Bölümlerin rotası `app_menu.dart` içindedir.
abstract final class AppRoutes {
  static const startup = '/';
  static const intro = '/intro';
  static const login = '/login';
  static const register = '/register';
  static const changePassword = '/change-password';
  static const assetNew = '/assets/new';
  static const assetScan = '/assets/scan';

  /// Okutma ekranı, elle yazma alanı odaklı.
  static const assetTypeCode = '$assetScan?type=1';
  static const search = '/search';
  static const ticketNew = '/tickets/new';
  static const assignmentNew = '/assignments/new';

  /// Zimmet listesi, istenen filtreyle (`AssignmentFilters.initial`).
  static const assignmentsPending = '/assignments?filter=pending';
  static const assignmentsActive = '/assignments?filter=active';
  static const assignmentsAll = '/assignments?filter=all';

  /// Bütün zimmetler, genel aramanın metniyle.
  static String assignmentsSearch(String query) =>
      '$assignmentsAll&q=${Uri.encodeQueryComponent(query)}';

  /// Yeni zimmet, [assetId] cihazı seçili.
  static String assignmentNewFor(int assetId) =>
      '$assignmentNew?assetId=$assetId';
  static String assignment(int id) => '/assignments/$id';
  static String assignmentReturn(int id) => '/assignments/$id/return';
  static String assignmentTransfer(int id) => '/assignments/$id/transfer';

  /// Bakım listesi, istenen süzgeçle (`MaintenanceFilters.initial`).
  static const maintenanceOverdue = '/maintenance?filter=overdue';
  static const maintenanceUpcoming = '/maintenance?filter=upcoming';
  static const maintenanceAll = '/maintenance?filter=all';
  static String maintenanceSearch(String query) =>
      '$maintenanceAll&q=${Uri.encodeQueryComponent(query)}';
  static String maintenanceOf(int assetId) => '/maintenance?assetId=$assetId';
  static String maintenance(int id) => '/maintenance/$id';
  static String maintenanceEdit(int id) => '/maintenance/$id/edit';
  static const maintenanceNew = '/maintenance/new';

  /// Yeni bakım, [assetId] cihazı seçili; [ticketId] verilirse talebe bağlı.
  static String maintenanceNewFor(int assetId, {int? ticketId}) =>
      '$maintenanceNew?assetId=$assetId'
      '${ticketId == null ? '' : '&ticketId=$ticketId'}';

  static const userNew = '/users/new';
  static String user(int id) => '/users/$id';

  static const categoryNew = '/categories/new';
  static String categoryEdit(int id) => '/categories/$id/edit';
  static const departmentNew = '/departments/new';
  static String departmentEdit(int id) => '/departments/$id/edit';

  /// Yeni talep, [assetId] cihazı seçili.
  static String ticketNewFor(int assetId) => '$ticketNew?assetId=$assetId';
}

/// Korumalı ekranların tek kontrol noktası (R13; auth.md ve dashboard.md "Yetkilendirme").
/// Gidilmesi gereken adresi, istenen adres uygunsa null döner. Önce oturuma, sonra role bakar.
String? redirectFor({
  required AuthStatus status,
  required bool mustChangePassword,
  required String location,
  UserRole? role,
  bool introSeen = true,
}) {
  String? unless(Set<String> allowed, String target) =>
      allowed.contains(location) ? null : target;

  switch (status) {
    case AuthStatus.unknown:
      return unless({AppRoutes.startup}, AppRoutes.startup);
    case AuthStatus.signedOut:
      // Tanıtım girişten önce bir kez gösterilir (FR-68).
      if (!introSeen) return unless({AppRoutes.intro}, AppRoutes.intro);
      return unless({AppRoutes.login, AppRoutes.register}, AppRoutes.login);
    case AuthStatus.signedIn:
      if (mustChangePassword) {
        return unless({AppRoutes.changePassword}, AppRoutes.changePassword);
      }
      const beforeSignIn = {
        AppRoutes.startup,
        AppRoutes.login,
        AppRoutes.register,
      };
      if (beforeSignIn.contains(location)) return AppSection.home.route;
      final section = sectionOf(location);
      final action = actionForPath(location);
      // Menüde olmayan ve yetki istemeyen adres.
      if (section == null && action == null) return null;
      return role != null &&
              (section == null || canOpen(role, section)) &&
              (action == null || can(role, action))
          ? null
          : AppSection.home.route;
  }
}

/// Oturum durumu değişince [redirectFor] yeniden çalışır; ekranlar elle yönlendirme yapmaz.
///
/// Tercihler dinlenmez, yalnızca okunur: tanıtım bitince ekran girişi kendisi açar. Dinlenseydi
/// yığın yeniden kurulur, Yardım'dan açılan tanıtım kapanırken geri gelirdi.
GoRouter createRouter(AuthProvider auth, SettingsProvider settings) {
  // Detay ve form ekranları alt menünün üstünde, bu en dış gezginde açılır.
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.startup,
    refreshListenable: auth,
    redirect: (context, state) => redirectFor(
      status: auth.status,
      mustChangePassword: auth.mustChangePassword,
      location: state.matchedLocation,
      role: auth.user?.role,
      introSeen: settings.introSeen,
    ),
    // Tanımsız adres: açılış adresi üzerinden ana sayfaya veya girişe gidilir.
    onException: (context, state, router) => router.go(AppRoutes.startup),
    routes: [
      GoRoute(
        path: AppRoutes.startup,
        builder: (context, state) => const StartupScreen(),
      ),
      GoRoute(
        path: AppRoutes.intro,
        builder: (context, state) => const IntroScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      // Alt menüdeki kök sayfalar: her sekme kendi durumunu korur.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppScaffold(shell: shell),
        branches: [
          for (final section in tabSections)
            StatefulShellBranch(routes: [_sectionRoute(section, rootKey)]),
        ],
      ),
      // "Diğer" sayfasındaki bölümler menünün üstünde tam ekran açılır.
      for (final section in moreSections) _sectionRoute(section, rootKey),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) => const SearchScreen(),
      ),
    ],
  );
}

GoRoute _sectionRoute(AppSection section, GlobalKey<NavigatorState> rootKey) =>
    GoRoute(
      path: section.route,
      builder: (context, state) => switch (section) {
        AppSection.home => const HomeScreen(),
        AppSection.assets => const AssetListScreen(),
        AppSection.tickets => const TicketListScreen(),
        AppSection.assignments => AssignmentListScreen(
          initialFilter: state.uri.queryParameters['filter'],
          initialQuery: state.uri.queryParameters['q'] ?? '',
        ),
        AppSection.maintenance => MaintenanceListScreen(
          initialFilter: state.uri.queryParameters['filter'],
          initialQuery: state.uri.queryParameters['q'] ?? '',
          assetId: int.tryParse(state.uri.queryParameters['assetId'] ?? ''),
        ),
        AppSection.reports => const ReportsScreen(),
        AppSection.categories => const CategoryListScreen(),
        AppSection.departments => const DepartmentListScreen(),
        AppSection.audit => const AuditListScreen(),
        AppSection.notifications => const NotificationListScreen(),
        AppSection.more => const MoreScreen(),
        AppSection.profile => const ProfileScreen(),
        AppSection.settings => const SettingsScreen(),
        AppSection.help => const HelpScreen(),
        AppSection.about => const AboutScreen(),
        AppSection.users => UserListScreen(
          initialFilter: state.uri.queryParameters['filter'],
        ),
      },
      routes: [
        if (section == AppSection.assets) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const AssetFormScreen(),
          ),
          GoRoute(
            path: 'scan',
            parentNavigatorKey: rootKey,
            builder: (context, state) => AssetScanScreen(
              startsWithTyping: state.uri.queryParameters.containsKey('type'),
            ),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => AssetDetailScreen(
              assetId: _id(state),
              specType: SpecType.values.asNameMap()[state.extra],
            ),
            routes: [
              GoRoute(
                path: 'edit',
                parentNavigatorKey: rootKey,
                builder: (context, state) =>
                    AssetFormScreen(assetId: _id(state)),
              ),
            ],
          ),
        ],
        if (section == AppSection.tickets) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => TicketFormScreen(
              assetId: int.tryParse(state.uri.queryParameters['assetId'] ?? ''),
            ),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => TicketDetailScreen(
              ticketId: _id(state),
              category: TicketCategory.values.asNameMap()[state.extra],
            ),
          ),
        ],
        if (section == AppSection.assignments) ...[
          // ":id" yalnızca rakam kabul eder; yine de sabit adres önce gelir.
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => AssignmentFormScreen.assign(
              assetId: int.tryParse(state.uri.queryParameters['assetId'] ?? ''),
            ),
          ),
          GoRoute(
            path: r':id(\d+)/return',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                AssignmentFormScreen.giveBack(assignmentId: _id(state)),
          ),
          GoRoute(
            path: r':id(\d+)/transfer',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                AssignmentFormScreen.transfer(assignmentId: _id(state)),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => AssignmentDetailScreen(
              assignmentId: _id(state),
              state: AssignmentState.values.asNameMap()[state.extra],
            ),
          ),
        ],
        if (section == AppSection.maintenance) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => MaintenanceFormScreen.plan(
              assetId: int.tryParse(state.uri.queryParameters['assetId'] ?? ''),
              ticketId: int.tryParse(
                state.uri.queryParameters['ticketId'] ?? '',
              ),
            ),
          ),
          GoRoute(
            path: r':id(\d+)/edit',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                MaintenanceFormScreen.edit(maintenanceId: _id(state)),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => MaintenanceDetailScreen(
              maintenanceId: _id(state),
              icon: _maintenanceIcon(state.extra),
            ),
          ),
        ],
        if (section == AppSection.categories) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const CategoryFormScreen(),
          ),
          GoRoute(
            path: r':id(\d+)/edit',
            parentNavigatorKey: rootKey,
            builder: (context, state) => CategoryFormScreen(id: _id(state)),
          ),
        ],
        if (section == AppSection.departments) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const DepartmentFormScreen(),
          ),
          GoRoute(
            path: r':id(\d+)/edit',
            parentNavigatorKey: rootKey,
            builder: (context, state) => DepartmentFormScreen(id: _id(state)),
          ),
        ],
        if (section == AppSection.users) ...[
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            builder: (context, state) => const UserFormScreen(),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => UserDetailScreen(userId: _id(state)),
          ),
        ],
      ],
    );

/// Listenin gönderdiği durum adının ikonu; adresle veya bildirimden gelindiyse null.
IconData? _maintenanceIcon(Object? extra) {
  if (extra == MaintenanceStatusFilter.overdue.name) {
    return StatusChip.maintenanceIconOf(
      MaintenanceStatus.planned,
      isOverdue: true,
    );
  }
  final status = MaintenanceStatus.values.asNameMap()[extra];
  return status == null ? null : StatusChip.maintenanceIconOf(status);
}

/// Adresteki kayıt numarası; rota yalnızca rakam kabul eder.
int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);
