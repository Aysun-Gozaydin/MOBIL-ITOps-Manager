import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../core/app_colors.dart';
import '../core/app_motion.dart';
import '../core/app_theme.dart';
import 'pressable.dart';

/// Satır sola kaydırılınca açılan işlem. [removesRow] değilse satır silinmez, yerine döner.
class RowSwipeAction {
  const RowSwipeAction({
    required this.icon,
    required this.label,
    required this.module,
    required this.onTriggered,
    this.removesRow = false,
  });

  final IconData icon;
  final String label;
  final AppModule module;

  /// Kendisi işlem yapmaz; seçim paneli açar. [removesRow] ise satırı listeden hemen çıkarır.
  final VoidCallback onTriggered;

  /// Silme: satır yerine dönmez, zemin hata rengindedir.
  final bool removesRow;
}

/// Kart içindeki satırlar listedekinden dardır: altındaki [AppListRow]'ların etiketi alta iner,
/// yazılar kesilmez (genel arama).
class NarrowRows extends InheritedWidget {
  const NarrowRows({super.key, required super.child});

  static bool _isIn(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NarrowRows>() != null;

  @override
  bool updateShouldNotify(NarrowRows oldWidget) => false;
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
    this.secondTrailing,
    this.trailingBelowOnPhone = false,
    this.swipeAction,
    this.note,
    this.isUnread,
    this.menu,
  });

  final Widget leading;
  final String title;
  final String? details;
  final Widget? trailing;

  /// İkinci etiket: yandayken birincinin altında, alta inince yanında durur.
  final Widget? secondTrailing;

  /// Etiketi uzun olan listede telefonda etiket alta iner; yanda kalsa başlığı ve ayrıntıyı keser.
  final bool trailingBelowOnPhone;
  final VoidCallback onTap;

  /// Yetkisi olmayan rolde veya kilitli kayıtta verilmez.
  final RowSwipeAction? swipeAction;

  /// Ayrıntının altında ayrı satır; ayrıntı uzayınca kesilmez.
  final String? note;

  /// Okunma bilgisi olan listede verilir: okunmamış satır noktalı, kalın ve hafif renkli zeminlidir.
  final bool? isUnread;

  /// Satırın sağındaki ayrı düğme; dokunması satırı açmaz.
  final Widget? menu;

  Widget _title(ThemeData theme) => Text(
    title,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: theme.textTheme.titleMedium?.copyWith(
      fontWeight: switch (isUnread) {
        true => FontWeight.w700,
        false => FontWeight.w400,
        null => null,
      },
    ),
  );

  /// Okunmamış satırın zemini.
  static Color unreadColor(ColorScheme colors) =>
      Color.alphaBlend(colors.primary.withValues(alpha: 0.08), colors.surface);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) > AppSizes.largeTextScale;
    // Yazı büyütülünce etiket başlığa yer bırakmaz; alta geçer.
    final stacked =
        NarrowRows._isIn(context) ||
        largeText ||
        (trailingBelowOnPhone &&
            MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint);
    final unread = isUnread ?? false;
    Widget row = MergeSemantics(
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
                    if (unread)
                      // Renk tek başına anlatmaz: nokta ve kalın yazı da var (NFR-10).
                      Row(
                        spacing: AppSizes.sm,
                        children: [
                          _UnreadDot(theme.colorScheme.primary),
                          Expanded(child: _title(theme)),
                        ],
                      )
                    else
                      _title(theme),
                    if (details != null)
                      Text(
                        details!,
                        // Büyük yazıda satırlar uzar; ikinci bilgi (sahip, tarih) kesilmesin.
                        maxLines: largeText ? null : 2,
                        overflow: largeText ? null : TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (note != null)
                      Text(
                        note!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (stacked && trailing != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.xs),
                        child: Wrap(
                          spacing: AppSizes.xs,
                          runSpacing: AppSizes.xs,
                          children: [trailing!, ?secondTrailing],
                        ),
                      ),
                  ],
                ),
              ),
              if (!stacked && trailing != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSizes.xs,
                  children: [trailing!, ?secondTrailing],
                ),
            ],
          ),
        ),
      ),
    );

    if (menu != null) {
      row = Row(
        children: [
          Expanded(child: row),
          menu!,
        ],
      );
    }
    final surface = unread
        ? unreadColor(theme.colorScheme)
        : theme.colorScheme.surface;

    final action = swipeAction;
    if (action == null) {
      return unread ? ColoredBox(color: surface, child: row) : row;
    }
    final palette = context.moduleColors(action.module);
    final (background, foreground) = action.removesRow
        ? (theme.colorScheme.error, theme.colorScheme.onError)
        : (palette.accent, palette.onAccent);
    final duration = AppMotion.of(context, AppMotion.medium);
    return Semantics(
      // Kaydıramayan ekran okuyucu kullanıcısı aynı işi menüden açar.
      customSemanticsActions: {
        CustomSemanticsAction(label: action.label): action.onTriggered,
      },
      child: Dismissible(
        // Aynı kayıt yeniden çizilince yarım kalan kaydırma sıfırlanmasın.
        key: ValueKey(key ?? title),
        direction: DismissDirection.endToStart,
        movementDuration: duration,
        // Animasyonlar kapalıyken satır beklemeden kalkar.
        resizeDuration: duration == Duration.zero ? null : duration,
        onDismissed: (_) => action.onTriggered(),
        confirmDismiss: (_) async {
          if (action.removesRow) return true;
          // Panel açılırken satır yerine döner.
          action.onTriggered();
          return false;
        },
        background: ColoredBox(
          color: background,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: AppSizes.sm,
              children: [
                Text(
                  action.label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: foreground,
                  ),
                ),
                // En sağda: kaydırmaya başlar başlamaz ilk görünen şey ikondur.
                Icon(action.icon, color: foreground),
              ],
            ),
          ),
        ),
        // Kayan satırın altındaki renk, satır yerindeyken görünmesin.
        child: ColoredBox(color: surface, child: row),
      ),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Okunmamış',
    child: Container(
      width: AppSizes.sm,
      height: AppSizes.sm,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
