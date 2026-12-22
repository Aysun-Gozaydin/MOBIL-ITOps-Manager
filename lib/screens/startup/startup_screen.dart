import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_config.dart';
import '../../core/app_theme.dart';
import '../../core/view_status.dart';
import '../../models/health_info.dart';
import '../../providers/startup_provider.dart';
import '../../repositories/health_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/async_view.dart';

/// Geçici açılış ekranı (Adım 5): bulut backend'inin sağlık kontrolünü gösterir.
/// Adım 6'da token kontrolü eklenip giriş ekranına yönlendirecek.
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StartupProvider(
        repository: HealthRepository(context.read<ApiClient>()),
        isConfigured: context.read<AppConfig>().isConfigured,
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
          icon: Icons.settings_outlined,
          message: 'Sunucu adresi ayarlanmamış',
          isError: true,
          detail: Text(
            'Uygulamayı şu komutla çalıştırın:\n'
            'flutter run --dart-define-from-file=config/cloud.json',
            textAlign: TextAlign.center,
          ),
        ),
        StartupStatus.checking => const StatusMessage(
          icon: Icons.cloud_sync_outlined,
          message: 'Sunucuya bağlanılıyor...',
          detail: CircularProgressIndicator(),
        ),
        StartupStatus.waking => StatusMessage(
          icon: Icons.bedtime_outlined,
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
        StartupStatus.ready => StatusMessage(
          icon: Icons.check_circle_outline,
          message: 'Sunucu hazır',
          detail: _HealthCard(
            health: provider.health!,
            seconds: provider.elapsedSeconds,
          ),
          action: FilledButton.tonalIcon(
            onPressed: provider.check,
            icon: const Icon(Icons.refresh),
            label: const Text('Yeniden kontrol et'),
          ),
        ),
      },
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.health, required this.seconds});

  final HealthInfo health;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          Flexible(
            child: Text(
              value,
              style: textTheme.titleSmall,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row('Veritabanı', health.database),
            row('PostgreSQL sürümü', health.serverVersion),
            row('Departman', '${health.departmentCount}'),
            row('Çalışan', '${health.employeeCount}'),
            row('Cihaz kategorisi', '${health.assetCategoryCount}'),
            row('Cevap süresi', '$seconds sn'),
            const SizedBox(height: AppSizes.md),
            Text(
              'Giriş ekranı Adım 6\'da eklenecek.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
