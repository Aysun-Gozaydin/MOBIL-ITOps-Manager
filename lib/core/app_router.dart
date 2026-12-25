import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../models/enums.dart';
import '../providers/auth_provider.dart';
import '../screens/assets/asset_detail_screen.dart';
import '../screens/assets/asset_form_screen.dart';
import '../screens/assets/asset_list_screen.dart';
import '../screens/assets/asset_scan_screen.dart';
import '../screens/auth/change_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/coming_soon_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/more/more_screen.dart';
import '../screens/startup/startup_screen.dart';
import '../widgets/app_scaffold.dart';
import 'app_menu.dart';
import 'permissions.dart';

/// Menü dışındaki rota adresleri (docs/05 "Ekran listesi"). Bölümlerin rotası `app_menu.dart` içindedir.
abstract final class AppRoutes {
  static const startup = '/';
  static const login = '/login';
  static const register = '/register';
  static const changePassword = '/change-password';
}

/// Korumalı ekranların tek kontrol noktası (R13; auth.md ve dashboard.md "Yetkilendirme").
/// Gidilmesi gereken adresi, istenen adres uygunsa null döner. Önce oturuma, sonra role bakar.
String? redirectFor({
  required AuthStatus status,
  required bool mustChangePassword,
  required String location,
  UserRole? role,
}) {
  String? unless(Set<String> allowed, String target) =>
      allowed.contains(location) ? null : target;

  switch (status) {
    case AuthStatus.unknown:
      return unless({AppRoutes.startup}, AppRoutes.startup);
    case AuthStatus.signedOut:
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
      if (section == null) return null;
      final action = actionForPath(location);
      return role != null &&
              canOpen(role, section) &&
              (action == null || can(role, action))
          ? null
          : AppSection.home.route;
  }
}

/// Oturum durumu değişince [redirectFor] yeniden çalışır; ekranlar elle yönlendirme yapmaz.
GoRouter createRouter(AuthProvider auth) {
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
    ),
    // Tanımsız adres: açılış adresi üzerinden ana sayfaya veya girişe gidilir.
    onException: (context, state, router) => router.go(AppRoutes.startup),
    routes: [
      GoRoute(
        path: AppRoutes.startup,
        builder: (context, state) => const StartupScreen(),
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
    ],
  );
}

GoRoute _sectionRoute(AppSection section, GlobalKey<NavigatorState> rootKey) =>
    GoRoute(
      path: section.route,
      builder: (context, state) => switch (section) {
        AppSection.home => const HomeScreen(),
        AppSection.assets => const AssetListScreen(),
        AppSection.more => const MoreScreen(),
        // Kalan bölümler Adım 8-13'te kendi ekranlarıyla değiştirilecek.
        _ => ComingSoonScreen(section: section),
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
            builder: (context, state) => const AssetScanScreen(),
          ),
          GoRoute(
            path: r':id(\d+)',
            parentNavigatorKey: rootKey,
            builder: (context, state) => AssetDetailScreen(assetId: _id(state)),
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
      ],
    );

/// Adresteki kayıt numarası; rota yalnızca rakam kabul eder.
int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);
