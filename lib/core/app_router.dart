import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/change_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/startup/startup_screen.dart';

/// Rota adresleri (docs/05 "Ekran listesi").
abstract final class AppRoutes {
  static const startup = '/';
  static const login = '/login';
  static const register = '/register';
  static const changePassword = '/change-password';
  static const home = '/home';
}

/// Korumalı ekranların tek kontrol noktası (R13, docs/modules/auth.md "Yetkilendirme").
/// Gidilmesi gereken adresi, istenen adres uygunsa null döner. Rol kontrolü Adım 7'de eklenecek.
String? redirectFor({
  required AuthStatus status,
  required bool mustChangePassword,
  required String location,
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
      return beforeSignIn.contains(location) ? AppRoutes.home : null;
  }
}

/// Oturum durumu değişince [redirectFor] yeniden çalışır; ekranlar elle yönlendirme yapmaz.
GoRouter createRouter(AuthProvider auth) => GoRouter(
  initialLocation: AppRoutes.startup,
  refreshListenable: auth,
  redirect: (context, state) => redirectFor(
    status: auth.status,
    mustChangePassword: auth.mustChangePassword,
    location: state.matchedLocation,
  ),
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
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
  ],
);
