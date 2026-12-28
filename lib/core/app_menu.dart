import 'package:flutter/material.dart';

import '../models/enums.dart';
import 'app_icons.dart';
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
    AppSection.categories => '/categories',
    AppSection.departments => '/departments',
    AppSection.audit => '/audit-logs',
    AppSection.profile => '/profile',
    AppSection.settings => '/settings',
    AppSection.help => '/help',
    AppSection.about => '/about',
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
    AppSection.categories => 'Kategoriler',
    AppSection.departments => 'Departmanlar',
    AppSection.audit => 'Denetim kaydı',
    AppSection.profile => 'Profil',
    AppSection.settings => 'Ayarlar',
    AppSection.help => 'Yardım',
    AppSection.about => 'Hakkında',
  };

  IconData get icon => switch (this) {
    AppSection.home => AppIcons.home,
    AppSection.assets => AppIcons.devices,
    AppSection.tickets => AppIcons.confirmationNumber,
    AppSection.notifications => AppIcons.notifications,
    AppSection.more => AppIcons.menu,
    AppSection.assignments => AppIcons.assignmentInd,
    AppSection.maintenance => AppIcons.build,
    AppSection.reports => AppIcons.barChart,
    AppSection.users => AppIcons.group,
    AppSection.categories => AppIcons.category,
    AppSection.departments => AppIcons.apartment,
    AppSection.audit => AppIcons.history,
    AppSection.profile => AppIcons.person,
    AppSection.settings => AppIcons.settings,
    AppSection.help => AppIcons.help,
    AppSection.about => AppIcons.info,
  };
}

/// Listesi yapılmış bölümler; "Tümünü gör ›" yalnızca bunlarda çıkar. Her modül kendini ekler.
const sectionsWithList = {
  AppSection.assets,
  AppSection.tickets,
  AppSection.assignments,
  AppSection.maintenance,
};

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
