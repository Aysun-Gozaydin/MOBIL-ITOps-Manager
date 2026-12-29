import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import 'centered_content.dart';

/// Listenin güncel olmadığını ve ne zaman alındığını söyleyen şerit (FR-63, docs/05).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.updatedAt,
    required this.onRetry,
  });

  final DateTime updatedAt;

  /// "Yenile": listenin sonundaki "Tekrar dene" ile karışmasın diye adı farklıdır.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (background, foreground) = theme.extension<StatusColors>()!.of(
      StatusTone.warning,
    );
    return ColoredBox(
      color: background,
      child: SafeArea(
        top: false,
        bottom: false,
        child: CenteredContent(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenPadding,
            ),
            child: Row(
              spacing: AppSizes.sm,
              children: [
                Icon(AppIcons.cloudOff, color: foreground),
                Expanded(
                  // Şerit çıkınca ekran okuyucu kendiliğinden okur.
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Çevrimdışı · Son güncelleme ${formatDateTime(updatedAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: foreground),
                  onPressed: onRetry,
                  child: const Text('Yenile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
