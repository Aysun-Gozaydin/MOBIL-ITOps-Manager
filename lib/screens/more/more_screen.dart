import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/aligned_app_bar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/module_badge.dart';
import 'widgets/pending_users_text.dart';

/// "Diğer" sayfası: alt menüye sığmayan bölümler (FR-09). Üstteki kart Profil'i açar;
/// parola Profil'de, çıkış Ayarlar'dadır. Başvuruları onaylayan rol bekleyenlerin sayısını görür (FR-48).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AlignedAppBar(
        contentWidth: AppSizes.maxFormWidth + 2 * AppSizes.screenPadding,
        title: Text(AppSection.more.label(user.role)),
      ),
      body: FormBody(
        children: [
          AppCard(
            onTap: () => context.push(AppSection.profile.route),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.lg),
              child: Row(
                spacing: AppSizes.lg,
                children: [
                  // Ad yanında yazar; ekran okuyucu iki kez söylemesin.
                  ExcludeSemantics(child: InitialsAvatar(name: user.fullName)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSizes.xs,
                      children: [
                        Text(user.fullName, style: textTheme.titleLarge),
                        Text(user.email, style: textTheme.bodyMedium),
                        Text(user.role.label, style: textTheme.titleSmall),
                      ],
                    ),
                  ),
                  const Icon(AppIcons.chevronRight),
                ],
              ),
            ),
          ),
          AppCard(
            child: Column(
              children: [
                for (final section in moreMenuFor(user.role))
                  ListTile(
                    leading: ModuleBadge(
                      module: AppModule.of(section),
                      icon: section.icon,
                    ),
                    title: Text(section.label(user.role)),
                    subtitle:
                        section == AppSection.users &&
                            can(user.role, AppAction.userChangeStatus)
                        ? const PendingUsersText()
                        : null,
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => context.push(section.route),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
