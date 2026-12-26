import 'package:flutter/material.dart';

import '../core/app_haptics.dart';
import '../core/app_icons.dart';
import '../core/app_motion.dart';
import '../core/app_theme.dart';

/// Alttan açılan panel: tutamaç, başlık ve kaydırılabilir içerik. Filtre ve işlem seçiminde kullanılır.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) {
  // Odak sayfadaki alanda kalırsa panel kapanınca klavye yeniden açılır.
  FocusManager.instance.primaryFocus?.unfocus();
  final duration = AppMotion.of(context, AppMotion.medium);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: AppSizes.maxFormWidth),
    sheetAnimationStyle: AnimationStyle(
      duration: duration,
      reverseDuration: duration,
    ),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        // Panelde yazı alanı varsa klavye üzerini örtmesin.
        padding: EdgeInsets.only(
          left: AppSizes.screenPadding,
          right: AppSizes.screenPadding,
          bottom: AppSizes.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.lg,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            builder(context),
          ],
        ),
      ),
    ),
  );
}

/// Tek seçim paneli; şimdiki seçim işaretlidir. Vazgeçilirse null döner.
Future<T?> showOptionSheet<T extends Object>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required T? current,
  required String Function(T) labelOf,
  String? Function(T)? detailOf,
}) => showAppSheet<T>(
  context: context,
  title: title,
  builder: (context) => Column(
    children: [
      for (final option in options)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(labelOf(option)),
          subtitle: switch (detailOf?.call(option)) {
            final detail? => Text(detail),
            null => null,
          },
          selected: option == current,
          trailing: option == current ? const Icon(AppIcons.check) : null,
          onTap: () {
            AppHaptics.selection();
            Navigator.pop(context, option);
          },
        ),
    ],
  ),
);
