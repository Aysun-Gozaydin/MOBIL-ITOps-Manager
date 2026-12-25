import 'package:flutter/material.dart';

import '../models/enums.dart';
import 'permissions.dart';

/// Bölümlerin görünen adı, ikonu ve rotası (docs/05 "Role göre menü").
/// Kimin hangi bölümü göreceği burada değil, `permissions.dart` içinde belirlenir.
extension AppSectionMenu on AppSection {
  String get route => switch (this) {
    AppSection.home => '/home',
    AppSection.assets => '/assets',
    AppSection.tickets => '/tickets',
    AppSection.notifications => '/notifications',
    AppSection.more => '/more',
    AppSection.assignments => '/assignments',
    AppSection.maintenance => '/maintenance',
    AppSection.reports => '/reports',
    AppSection.users => '/users',
    AppSection.profile => '/profile',
    AppSection.settings => '/settings',
  };

  /// Yalnızca kendi kayıtlarını gören rolde ad da bunu söyler ("Cihazlarım").
  String label(UserRole role) => switch (this) {
    AppSection.home => 'Ana sayfa',
    AppSection.assets =>
      can(role, AppAction.assetListAll) ? 'Cihazlar' : 'Cihazlarım',
    // Talep listesinin ucu ortaktır; bütün talepleri görebilen rol atama da yapabilir (docs/06).
    AppSection.tickets =>
      can(role, AppAction.ticketAssign) ? 'Talepler' : 'Taleplerim',
    AppSection.notifications => 'Bildirimler',
    AppSection.more => 'Diğer',
    AppSection.assignments =>
      can(role, AppAction.assignmentListAll) ? 'Zimmetler' : 'Zimmetlerim',
    AppSection.maintenance => 'Bakımlar',
    AppSection.reports => 'Raporlar',
    AppSection.users => 'Kullanıcılar',
    AppSection.profile => 'Profil',
    AppSection.settings => 'Ayarlar',
  };

  IconData get icon => switch (this) {
    AppSection.home => Icons.home_outlined,
    AppSection.assets => Icons.devices_outlined,
    AppSection.tickets => Icons.confirmation_number_outlined,
    AppSection.notifications => Icons.notifications_outlined,
    AppSection.more => Icons.menu,
    AppSection.assignments => Icons.assignment_ind_outlined,
    AppSection.maintenance => Icons.build_outlined,
    AppSection.reports => Icons.bar_chart_outlined,
    AppSection.users => Icons.group_outlined,
    AppSection.profile => Icons.person_outline,
    AppSection.settings => Icons.settings_outlined,
  };

  /// Alt menüde seçili sekmenin dolu ikonu.
  IconData get selectedIcon => switch (this) {
    AppSection.home => Icons.home,
    AppSection.assets => Icons.devices,
    AppSection.tickets => Icons.confirmation_number,
    AppSection.notifications => Icons.notifications,
    _ => icon,
  };
}

/// Adresin ait olduğu bölüm; alt adresler de dahildir (`/maintenance/5` → bakım).
/// Hiçbir bölüme ait değilse null (örnek: `/login`).
AppSection? sectionOf(String location) {
  for (final section in AppSection.values) {
    if (location == section.route || location.startsWith('${section.route}/')) {
      return section;
    }
  }
  return null;
}
