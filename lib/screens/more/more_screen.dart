import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/form_widgets.dart';

/// "Diğer" sayfası: alt menüye sığmayan bölümler, parola ve çıkış (FR-05, FR-08, FR-09).
/// Parola ve çıkış Adım 11'de Profil ve Ayarlar ekranlarına taşınacak.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(AppSection.more.label(user.role))),
      body: FormBody(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.lg),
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
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final section in moreMenuFor(user.role))
                  ListTile(
                    leading: Icon(section.icon),
                    title: Text(section.label(user.role)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(section.route),
                  ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.changePassword),
            icon: const Icon(Icons.lock_outline),
            label: const Text('Parolamı değiştir'),
          ),
          OutlinedButton.icon(
            onPressed: auth.logout,
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
  }
}
