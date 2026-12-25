import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/app_theme.dart';
import '../core/view_status.dart';
import 'centered_content.dart';

/// Veri çeken her ekranın ortak Loading / Error / Empty / Data görünümü (docs/05, NFR-01).
/// Ekran yalnızca durumu ve veriyi verir; dört durumun görünümü her ekranda aynıdır.
class AsyncView extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.status,
    required this.builder,
    this.error,
    this.onRetry,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyMessage = 'Henüz kayıt yok',
    this.emptyAction,
  });

  final ViewStatus status;

  /// Veri varken gösterilecek içerik.
  final WidgetBuilder builder;

  /// Hata durumunda mesajı gösterilir (teknik ayrıntı yok, NFR-04).
  final AppException? error;

  /// "Tekrar dene" düğmesi; verilmezse düğme gösterilmez.
  final VoidCallback? onRetry;

  final IconData emptyIcon;
  final String emptyMessage;

  /// Boş durumda isteğe bağlı işlem düğmesi (örnek: "Yeni talep").
  final Widget? emptyAction;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ViewStatus.loading => const Center(child: CircularProgressIndicator()),
      ViewStatus.data => builder(context),
      ViewStatus.empty => StatusMessage(
        icon: emptyIcon,
        message: emptyMessage,
        action: emptyAction,
      ),
      ViewStatus.error => StatusMessage(
        icon: error?.type == AppErrorType.network
            ? Icons.cloud_off_outlined
            : Icons.error_outline,
        message: error?.message ?? AppErrorMessages.server,
        isError: true,
        action: onRetry == null
            ? null
            : FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar dene'),
              ),
      ),
    };
  }
}

/// Ortada ikon + mesaj + isteğe bağlı düğme. Boş ve hata durumları ile açılış ekranı bunu kullanır.
/// Kaydırılabilir olduğu için yazı büyütüldüğünde veya ekran yatayken taşmaz.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.icon,
    required this.message,
    this.detail,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final Widget? detail;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isError
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(
                0,
                constraints.maxHeight - 2 * AppSizes.screenPadding,
              ),
            ),
            child: CenteredContent(
              maxWidth: AppSizes.maxFormWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: AppSizes.minTouchTarget, color: color),
                  const SizedBox(height: AppSizes.lg),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: AppSizes.md),
                    detail!,
                  ],
                  if (action != null) ...[
                    const SizedBox(height: AppSizes.xl),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
