import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../core/app_icons.dart';
import '../../core/app_info.dart';
import '../../core/app_theme.dart';
import '../../core/view_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/startup_provider.dart';
import '../../repositories/health_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/app_mark.dart';
import '../../widgets/async_view.dart';
import '../../widgets/centered_content.dart';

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

/// Açılış ekranının görünümü (FR-67); durumu [StartupProvider]'dan okur. Kontrol bitince
/// router hemen geçer, ekran güzel görünsün diye bekletilmez.
class StartupView extends StatelessWidget {
  const StartupView({super.key});

  @override
  Widget build(BuildContext context) => Theme(
    // Zemin iki temada da koyu indigodur; yazı ve düğmeler buna göre açık renkli olur.
    data: _onIndigo(),
    child: Builder(
      builder: (context) => Scaffold(
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          // Saat ve pil simgeleri indigo üzerinde okunsun.
          value: SystemUiOverlayStyle.light,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: context.moduleColors(AppModule.general).gradient,
              ),
            ),
            child: SizedBox.expand(
              child: _content(context.watch<StartupProvider>()),
            ),
          ),
        ),
      ),
    ),
  );

  /// Koyu temanın gri yüzeyleri indigo üzerinde yabancı durur; çizim ve düğme zemine uyar.
  static ThemeData _onIndigo() {
    final theme = AppTheme.dark;
    final gradient = theme
        .extension<ModuleColors>()!
        .of(AppModule.general)
        .gradient;
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        surfaceContainerHigh: gradient.last,
        secondaryContainer: ModulePalette.onGradient,
        onSecondaryContainer: gradient.first,
      ),
    );
  }

  Widget _content(StartupProvider provider) => switch (provider.status) {
    // ready: yönlendirme aynı anda yapılır, arada boş ekran görünmesin.
    StartupStatus.checking || StartupStatus.ready => const _Connecting(
      message: 'Sunucuya bağlanılıyor...',
    ),
    StartupStatus.waking => _Connecting(
      message: 'Sunucu uyanıyor, bu bir dakika kadar sürebilir',
      elapsedSeconds: provider.elapsedSeconds,
    ),
    StartupStatus.notConfigured => const _Problem(
      child: StatusMessage(
        icon: AppIcons.settings,
        message: 'Sunucu adresi ayarlanmamış',
        isError: true,
        detail: Text(
          'Uygulamayı şu komutla çalıştırın:\n'
          'flutter run --dart-define-from-file=config/cloud.json',
          textAlign: TextAlign.center,
        ),
      ),
    ),
    StartupStatus.error => _Problem(
      child: AsyncView(
        status: ViewStatus.error,
        error: provider.error,
        onRetry: provider.check,
        builder: (_) => const SizedBox.shrink(),
      ),
    ),
  };
}

/// Ortada işaret ve ad, altında bağlantı durumu.
class _Connecting extends StatelessWidget {
  const _Connecting({required this.message, this.elapsedSeconds});

  final String message;

  /// Yalnızca sunucu uyanırken verilir.
  final int? elapsedSeconds;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const color = ModulePalette.onGradient;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.xl),
          child: CenteredContent(
            maxWidth: AppSizes.maxFormWidth,
            child: Column(
              children: [
                const AppMark(color: color),
                const SizedBox(height: AppSizes.xl),
                Text(
                  AppInfo.name,
                  style: text.headlineMedium?.copyWith(color: color),
                ),
                const SizedBox(height: AppSizes.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: color),
                  ),
                ),
                if (elapsedSeconds != null) ...[
                  const SizedBox(height: AppSizes.xl),
                  LinearProgressIndicator(
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.24),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    '$elapsedSeconds sn',
                    style: text.bodyMedium?.copyWith(color: color),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hata ve ayar eksikliği: ad küçülür, yer mesaja kalır.
class _Problem extends StatelessWidget {
  const _Problem({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const color = ModulePalette.onGradient;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSizes.lg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSizes.lg,
              children: [
                const AppMark(color: color, size: AppSizes.badge),
                Flexible(
                  child: Text(
                    AppInfo.name,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
