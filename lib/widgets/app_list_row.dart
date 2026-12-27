import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../core/app_colors.dart';
import '../core/app_motion.dart';
import '../core/app_theme.dart';
import 'pressable.dart';

/// Satır sola kaydırılınca açılan işlem. Satır silinmez, yerine döner.
class RowSwipeAction {
  const RowSwipeAction({
    required this.icon,
    required this.label,
    required this.module,
    required this.onTriggered,
  });

  final IconData icon;
  final String label;
  final AppModule module;

  /// Kendisi işlem yapmaz; seçim paneli açar.
  final VoidCallback onTriggered;
}

/// Zengin liste satırı: ikon kutusu, başlık, gri ayrıntı, durum etiketi.
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.leading,
    required this.title,
    required this.onTap,
    this.details,
    this.trailing,
    this.trailingBelowOnPhone = false,
    this.swipeAction,
  });

  final Widget leading;
  final String title;
  final String? details;
  final Widget? trailing;

  /// Etiketi uzun olan listede telefonda etiket alta iner; yanda kalsa başlığı ve ayrıntıyı keser.
  final bool trailingBelowOnPhone;
  final VoidCallback onTap;

  /// Yetkisi olmayan rolde veya kilitli kayıtta verilmez.
  final RowSwipeAction? swipeAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Yazı büyütülünce etiket başlığa yer bırakmaz; alta geçer.
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > AppSizes.largeTextScale ||
        (trailingBelowOnPhone &&
            MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint);
    final row = MergeSemantics(
      child: Pressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.screenPadding,
            vertical: AppSizes.sm,
          ),
          child: Row(
            spacing: AppSizes.lg,
            children: [
              leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (details != null)
                      Text(
                        details!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (stacked && trailing != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.xs),
                        child: trailing,
                      ),
                  ],
                ),
              ),
              if (!stacked) ?trailing,
            ],
          ),
        ),
      ),
    );

    final action = swipeAction;
    if (action == null) return row;
    final palette = context.moduleColors(action.module);
    return Semantics(
      // Kaydıramayan ekran okuyucu kullanıcısı aynı işi menüden açar.
      customSemanticsActions: {
        CustomSemanticsAction(label: action.label): action.onTriggered,
      },
      child: Dismissible(
        // Aynı kayıt yeniden çizilince yarım kalan kaydırma sıfırlanmasın.
        key: ValueKey(key ?? title),
        direction: DismissDirection.endToStart,
        movementDuration: AppMotion.of(context, AppMotion.medium),
        confirmDismiss: (_) async {
          // Panel açılırken satır yerine döner.
          action.onTriggered();
          return false;
        },
        background: ColoredBox(
          color: palette.accent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: AppSizes.sm,
              children: [
                Text(
                  action.label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.onAccent,
                  ),
                ),
                // En sağda: kaydırmaya başlar başlamaz ilk görünen şey ikondur.
                Icon(action.icon, color: palette.onAccent),
              ],
            ),
          ),
        ),
        // Kayan satırın altındaki renk, satır yerindeyken görünmesin.
        child: ColoredBox(color: theme.colorScheme.surface, child: row),
      ),
    );
  }
}
