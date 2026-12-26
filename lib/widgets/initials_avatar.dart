import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Kişinin baş harfleri. Ekran okuyucu harfleri değil adı okur.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.module = AppModule.general,
  });

  final String name;
  final AppModule module;

  /// İlk ve son adın baş harfi, Türkçe büyütmeyle ("ışıl işler" → "Iİ").
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((word) => word.isEmpty);
    if (words.isEmpty) return '';
    return [
      words.first,
      if (words.length > 1) words.last,
    ].map((word) => _upper(word.characters.first)).join();
  }

  // Dart'ın toUpperCase'i "i" harfini "I" yapar.
  static String _upper(String letter) =>
      letter == 'i' ? 'İ' : letter.toUpperCase();

  @override
  Widget build(BuildContext context) {
    final palette = context.moduleColors(module);
    final initials = initialsOf(name);
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: AppSizes.badge,
        height: AppSizes.badge,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.container,
          shape: BoxShape.circle,
        ),
        child: initials.isEmpty
            ? Icon(Icons.person_outline, color: palette.onContainer)
            : Text(
                initials,
                // Daire sabit boyutludur; harfler büyütülünce dışına taşmasın.
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: palette.onContainer),
              ),
      ),
    );
  }
}
