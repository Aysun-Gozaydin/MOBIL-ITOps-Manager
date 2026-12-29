import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';
import '../models/enums.dart';

/// Kişinin baş harfleri. Ekran okuyucu harfleri değil adı okur.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.module = AppModule.general,
    this.onGradient = false,
  });

  final String name;
  final AppModule module;

  /// Gradyan başlıkta: beyaz zemin, modül renginde harf. Yumuşak zemin orada gradyana karışır.
  final bool onGradient;

  /// Kullanıcı yönetiminde rolün rengi. Rol ayrıca yazıyla da belirtilir (NFR-10).
  static AppModule moduleOf(UserRole role) => switch (role) {
    UserRole.admin => AppModule.general,
    UserRole.itStaff => AppModule.assignments,
    UserRole.employee => AppModule.management,
  };

  /// (zemin, harf); kontrastları testte ölçülür (K28).
  static (Color, Color) colorsOf(
    ModulePalette palette, {
    required bool onGradient,
  }) => onGradient
      ? (ModulePalette.onGradient, palette.gradient.first)
      : (palette.container, palette.onContainer);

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
    final (background, foreground) = colorsOf(
      context.moduleColors(module),
      onGradient: onGradient,
    );
    final initials = initialsOf(name);
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: AppSizes.badge,
        height: AppSizes.badge,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: initials.isEmpty
            ? Icon(AppIcons.person, color: foreground)
            : Text(
                initials,
                // Daire sabit boyutludur; harfler büyütülünce dışına taşmasın.
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: foreground),
              ),
      ),
    );
  }
}
