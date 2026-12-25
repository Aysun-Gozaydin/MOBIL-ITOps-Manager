import 'package:flutter/material.dart';

/// Ölçü sabitleri (docs/05 "Bileşenler" ve "Responsive kurallar").
/// Ekranlarda rastgele sayı yazılmaz; boşluk, köşe ve genişlik buradan alınır.
abstract final class AppSizes {
  // Boşluklar 4'ün katlarıdır.
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  /// Ekran kenar boşluğu.
  static const double screenPadding = 16;

  /// Kart ve giriş alanlarının köşe yarıçapı.
  static const double radius = 12;

  /// En küçük dokunma alanı (48 × 48 dp).
  static const double minTouchTarget = 48;

  /// Bu genişlik ve üstü tablet sayılır (alt menü yerine yan ray).
  static const double tabletBreakpoint = 600;

  /// Bu genişlik ve üstünde ana sayfa kartları 4 sütundur.
  static const double wideBreakpoint = 900;

  /// Ana sayfa kartlarının sütun sayısı: telefonda 2, tablette 3, geniş ekranda 4.
  static int cardColumns(double screenWidth) => screenWidth < tabletBreakpoint
      ? 2
      : screenWidth < wideBreakpoint
      ? 3
      : 4;

  /// Geniş ekranda liste içeriğinin en fazla genişliği.
  static const double maxListWidth = 720;

  /// Geniş ekranda formun en fazla genişliği.
  static const double maxFormWidth = 560;

  /// Geniş ekranda diyaloğun en fazla genişliği.
  static const double maxDialogWidth = 480;
}

/// Açık ve koyu tema. Bütün renkler indigo tohum renkten üretilir (docs/05 "Renkler").
abstract final class AppTheme {
  /// Tohum renk: indigo #283593.
  static const Color seedColor = Color(0xFF283593);

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      cardTheme: CardThemeData(shape: rounded, margin: EdgeInsets.zero),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
        ),
      ),
    );
  }
}
