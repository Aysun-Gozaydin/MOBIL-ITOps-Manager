import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/form_widgets.dart';

/// Geçici ana sayfa: oturumun açıldığını ve rolü gösterir.
/// Role göre menü ve özet kartları Adım 7'de gelecek; çıkış Adım 11'de Ayarlar'a taşınacak.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ana sayfa')),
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
