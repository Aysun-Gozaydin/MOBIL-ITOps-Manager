import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_config.dart';
import '../../core/app_icons.dart';
import '../../core/app_theme.dart';
import '../../core/view_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/startup_provider.dart';
import '../../repositories/health_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/async_view.dart';

/// Açılış kontrolü (`/`): sunucu beklenir, saklı oturum sınanır (FR-06).
/// Kontrol bitince router giriş ekranını veya ana sayfayı açar.
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StartupProvider(
        repository: HealthRepository(context.read<ApiClient>()),
        isConfigured: context.read<AppConfig>().isConfigured,
        restoreSession: context.read<AuthProvider>().restoreSession,
      )..check(),
      child: const StartupView(),
    );
  }
}

/// Açılış ekranının görünümü; durumu [StartupProvider]'dan okur.
class StartupView extends StatelessWidget {
  const StartupView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StartupProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('ITOps Mobile')),
      body: switch (provider.status) {
        StartupStatus.notConfigured => const StatusMessage(
          icon: AppIcons.settings,
          message: 'Sunucu adresi ayarlanmamış',
          isError: true,
          detail: Text(
            'Uygulamayı şu komutla çalıştırın:\n'
            'flutter run --dart-define-from-file=config/cloud.json',
            textAlign: TextAlign.center,
          ),
        ),
        // ready: yönlendirme aynı anda yapılır, arada boş ekran görünmesin.
        StartupStatus.checking || StartupStatus.ready => const StatusMessage(
          icon: AppIcons.cloudSync,
          message: 'Sunucuya bağlanılıyor...',
          detail: CircularProgressIndicator(),
        ),
        StartupStatus.waking => StatusMessage(
          icon: AppIcons.bedtime,
          message: 'Sunucu uyanıyor, bu bir dakika kadar sürebilir',
          detail: Column(
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: AppSizes.sm),
              Text('${provider.elapsedSeconds} sn'),
            ],
          ),
        ),
        StartupStatus.error => AsyncView(
          status: ViewStatus.error,
          error: provider.error,
          onRetry: provider.check,
          builder: (_) => const SizedBox.shrink(),
        ),
      },
    );
  }
}
