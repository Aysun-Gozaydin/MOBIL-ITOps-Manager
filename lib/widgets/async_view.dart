import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../core/view_status.dart';
import 'app_illustration.dart';
import 'centered_content.dart';
import 'skeleton.dart';

/// Veri çeken her ekranın ortak Loading / Error / Empty / Data görünümü (docs/05, NFR-01).
/// Ekran yalnızca durumu ve veriyi verir; dört durumun görünümü her ekranda aynıdır.
class AsyncView extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.status,
    required this.builder,
    this.error,
    this.onRetry,
    this.emptyIcon = AppIcons.inbox,
    this.emptyMessage = 'Henüz kayıt yok',
    this.emptyHint,
    this.emptyIllustration = IllustrationKind.empty,
    this.emptyAction,
    this.loading = const SkeletonList(),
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

  /// Boş durumda ne yapılacağını söyleyen açıklama.
  final String? emptyHint;
  final IllustrationKind emptyIllustration;

  /// Gelecek içeriğin biçiminde iskelet; verilmezse liste iskeleti.
  final Widget loading;

  /// Boş durumda isteğe bağlı işlem düğmesi (örnek: "Yeni talep").
  final Widget? emptyAction;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ViewStatus.loading => loading,
      ViewStatus.data => builder(context),
      ViewStatus.empty => StatusMessage(
        icon: emptyIcon,
        message: emptyMessage,
        hint: emptyHint,
        illustration: emptyIllustration,
        action: emptyAction,
      ),
      ViewStatus.error => StatusMessage(
        icon: error?.type == AppErrorType.network
            ? AppIcons.cloudOff
            : AppIcons.error,
        message: error?.message ?? AppErrorMessages.server,
        illustration: error?.type == AppErrorType.network
            ? IllustrationKind.offline
            : IllustrationKind.error,
        isError: true,
        action: onRetry == null
            ? null
            : FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(AppIcons.refresh),
                label: const Text('Tekrar dene'),
              ),
      ),
    };
  }
}

/// Ortada çizim + mesaj + isteğe bağlı düğme. Boş ve hata durumları ile açılış ekranı bunu kullanır.
/// Kaydırılabilir olduğu için yazı büyütüldüğünde veya ekran yatayken taşmaz.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.icon,
    required this.message,
    this.hint,
    this.illustration,
    this.detail,
    this.action,
    this.isError = false,
  });

  /// Çizimin ortasındaki ikon; [illustration] verilirse kullanılmaz.
  final IconData icon;
  final String message;

  /// Mesajın altındaki açıklama: ne yapılabilir?
  final String? hint;

  /// Verilmezse hata veya boş durum çizimi kullanılır.
  final IllustrationKind? illustration;
  final Widget? detail;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final content = CenteredContent(
            maxWidth: AppSizes.maxFormWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIllustration(
                  kind: illustration ?? IllustrationKind.empty,
                  isError: isError,
                  icon: icon,
                ),
                const SizedBox(height: AppSizes.xl),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                if (hint != null) ...[
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    hint!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (detail != null) ...[
                  const SizedBox(height: AppSizes.lg),
                  detail!,
                ],
                if (action != null) ...[
                  const SizedBox(height: AppSizes.xl),
                  action!,
                ],
              ],
            ),
          );
          // Kaydırılan bir sayfanın içindeyse (ana sayfa) kendisi kaymaz.
          if (!constraints.hasBoundedHeight) {
            return Padding(
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              child: content,
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0,
                  constraints.maxHeight - 2 * AppSizes.screenPadding,
                ),
              ),
              child: content,
            ),
          );
        },
      ),
    );
  }
}
