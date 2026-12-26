import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'centered_content.dart';

/// Detay sayfasının altındaki sabit çubuk: solda ikincil, sağda birincil işlem (P7).
/// `Scaffold.bottomNavigationBar`'a verilir; böylece içerik ve mesajlar altında kalmaz.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.primary, this.secondary});

  /// Dolu düğme; işlem kapalıysa yerine nedeni yazılır.
  final Widget primary;

  /// Çerçeveli düğme.
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLight = colors.brightness == Brightness.light;
    // Birincil işlemin adı uzundur, daha çok yer alır. Büyük yazıda eşitlenir; yoksa kısa düğmenin
    // sözcüğü bölünür.
    final isLargeText =
        MediaQuery.textScalerOf(context).scale(1) > AppSizes.largeTextScale;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isLight
            ? colors.surfaceContainerLowest
            : colors.surfaceContainer,
        boxShadow: isLight ? AppShadows.bottomBar : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.screenPadding,
            vertical: AppSizes.sm,
          ),
          child: CenteredContent(
            heightFactor: 1,
            child: Row(
              spacing: AppSizes.lg,
              children: [
                if (secondary != null)
                  Expanded(flex: isLargeText ? 1 : 2, child: secondary!),
                Expanded(flex: isLargeText ? 1 : 3, child: primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
