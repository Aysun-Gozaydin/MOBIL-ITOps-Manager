import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_haptics.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/card_action.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/info_row.dart';
import '../../widgets/section_card.dart';

/// Ekran 21: Ayarlar (FR-54, FR-08, FR-68 - FR-70). Sunucudan veri almaz, internetsiz açılır.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _themes = [
    (ThemeMode.system, 'Sistem', 'Telefonunuzun ayarını izler'),
    (ThemeMode.light, 'Açık', null),
    (ThemeMode.dark, 'Koyu', null),
  ];

  Future<void> _selectTheme(BuildContext context, ThemeMode mode) async {
    AppHaptics.selection();
    final saved = await context.read<SettingsProvider>().setThemeMode(mode);
    if (saved || !context.mounted) return;
    showMessage(
      context,
      'Seçiminiz kaydedilemedi, uygulama kapanınca eski görünüme döner.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    final themeMode = context.select<SettingsProvider, ThemeMode>(
      (settings) => settings.themeMode,
    );
    return Scaffold(
      appBar: AppBar(title: Text(AppSection.settings.label(user.role))),
      body: FormBody(
        maxWidth: AppSizes.maxListWidth,
        children: [
          SectionCard(
            title: 'Görünüm',
            spacing: 0,
            children: [
              for (final (mode, label, detail) in _themes)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    subtitle: detail == null ? null : Text(detail),
                    selected: mode == themeMode,
                    trailing: mode == themeMode
                        ? const Icon(AppIcons.check)
                        : null,
                    onTap: () => _selectTheme(context, mode),
                  ),
                ),
            ],
          ),
          SectionCard(
            title: 'Yardım ve bilgi',
            spacing: 0,
            children: [
              for (final (label, route) in [
                ('Yardım', AppSection.help.route),
                ('Tanıtımı yeniden göster', AppRoutes.intro),
                ('Hakkında', AppSection.about.route),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: () => context.push(route),
                ),
            ],
          ),
          SectionCard(
            title: 'Oturum',
            footer: CardAction(
              label: 'Çıkış yap',
              icon: AppIcons.logout,
              onPressed: auth.logout,
            ),
            children: [InfoRow(label: 'E-posta', value: user.email)],
          ),
        ],
      ),
    );
  }
}
