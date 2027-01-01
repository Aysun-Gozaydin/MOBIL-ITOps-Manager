import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_icons.dart';
import 'app_motion.dart';

/// Ölçü sabitleri (docs/05 "Bileşenler" ve "Responsive kurallar").
/// Ekranlarda rastgele sayı yazılmaz; boşluk, köşe ve genişlik buradan alınır.
abstract final class AppSizes {
  // Boşluklar 8'in katlarıdır; 4 yalnızca bir bileşenin içinde kullanılır.
  static const double xs = 4;
  static const double sm = 8;

  /// Yalnızca liste satırı kartının içi.
  static const double row = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Ekran kenar boşluğu.
  static const double screenPadding = 16;

  /// Kart, giriş alanı, düğme, panel ve diyaloğun köşe yarıçapı.
  static const double radius = 16;

  /// Etiket içindeki küçük ikon.
  static const double iconSmall = 16;

  /// Mini grafiğin yüksekliği.
  static const double sparkline = 32;

  /// Rapor grafiklerinde yatay çubuğun kalınlığı, aylık sütunun eni ve sütun grafiğin yüksekliği.
  static const double chartBar = 16;
  static const double chartColumn = 12;
  static const double chartHeight = 160;

  /// Basılan öğenin ölçeği.
  static const double pressedScale = 0.97;

  /// Material 3'te pasif yazının opaklığı.
  static const double disabledOpacity = 0.38;

  /// Yazı bundan fazla büyütülünce satırdaki etiket alta geçer.
  static const double largeTextScale = 1.15;

  /// Modül rozeti ve avatarın kenarı.
  static const double badge = 40;

  /// Dolgulu ikon kutusunun kenarı (sayı kartı ve cihaz satırı).
  static const double badgeLarge = 48;

  /// Boş durumdaki dairenin çapı, içindeki ikon ve köşesindeki büyüteç.
  static const double emptyCircle = 120;
  static const double emptyIcon = 64;

  /// Boş ve hata durumlarındaki çizimin kenarı.
  static const double illustration = 144;

  /// Ana sayfadaki arama çubuğunun yüksekliği.
  static const double searchBar = 56;

  /// Arama çubuğunun başlık kartına binen yarısı.
  static const double searchOverlap = 28;

  /// Hızlı işlem düğmesinin çapı.
  static const double quickAction = 56;

  /// İstatistik kartının iskeletteki yüksekliği.
  static const double statCard = 192;

  /// Tanıtım sayfasındaki çizim.
  static const double illustrationLarge = 200;

  /// Giriş ekranındaki marka alanının en fazla yüksekliği.
  static const double maxBrandHeight = 440;

  /// Bundan alçak ekranda (klavye açık, yatay) marka alanı tek satıra iner.
  static const double compactHeight = 560;

  /// Açılış ve Hakkında'daki uygulama işareti.
  static const double mark = 96;

  /// İnce çizgi ve küçük göstergenin kalınlığı.
  static const double hairline = 1;
  static const double stroke = 2;

  /// En küçük dokunma alanı (48 × 48 dp).
  static const double minTouchTarget = 48;

  /// Listenin altında, yüzen düğme için bırakılan boşluk: düğme (56), altındaki pay ve satırla arası.
  static const double fabClearance = 56 + 2 * lg;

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

/// Gölgeler (docs/05). Koyu temada görünmezler; orada yüzey tonu ayırır.
abstract final class AppShadows {
  /// Kart: yakın ve keskin + uzak ve yumuşak iki katman.
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x141A237E), offset: Offset(0, 1), blurRadius: 3),
    BoxShadow(color: Color(0x141A237E), offset: Offset(0, 6), blurRadius: 16),
  ];

  /// Başlık kartı.
  static const List<BoxShadow> low = [
    BoxShadow(color: Color(0x331A237E), offset: Offset(0, 2), blurRadius: 8),
  ];

  /// Detaydaki sabit işlem çubuğu; gölge yukarı düşer.
  static const List<BoxShadow> bottomBar = [
    BoxShadow(color: Color(0x0F000000), offset: Offset(0, -2), blurRadius: 12),
  ];

  /// Ana sayfadaki arama çubuğu.
  static const List<BoxShadow> search = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 8), blurRadius: 24),
  ];

  /// Yüzen düğme.
  static const List<BoxShadow> high = [
    BoxShadow(color: Color(0x29000000), offset: Offset(0, 8), blurRadius: 24),
  ];
}

/// Kartın yüzey tonu: açıkta beyaz, koyuda zeminden bir ton açık.
abstract final class AppSurfaces {
  /// Sayfa zemini: çok hafif indigo tonlu, kartlar üstünde ayrılır.
  static Color page(Brightness brightness) => brightness == Brightness.light
      ? const Color(0xFFF2F3FC)
      : const Color(0xFF11121B);

  static Color card(ColorScheme colors) => colors.brightness == Brightness.light
      ? colors.surfaceContainerLowest
      : colors.surfaceContainerHigh;
}

/// Açık ve koyu tema (docs/05 "Görsel tasarım dili").
abstract final class AppTheme {
  /// Ana renk: indigo #283593. Zemin ve yazı renkleri bundan üretilir.
  static const Color seedColor = Color(0xFF283593);

  static const String fontFamily = 'Inter';

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    var colors = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    // fromSeed açık temada daha soluk bir ton üretir; ana renk doğrudan verilir.
    if (brightness == Brightness.light) {
      colors = colors.copyWith(primary: seedColor, onPrimary: Colors.white);
    }
    colors = colors.copyWith(surface: AppSurfaces.page(brightness));
    final radius = BorderRadius.circular(AppSizes.radius);
    final rounded = RoundedRectangleBorder(borderRadius: radius);
    const minimumSize = Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: fontFamily,
      textTheme: _textTheme,
      extensions: [
        StatusColors(colors),
        ModuleColors(brightness),
        ChartColors(brightness),
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: AppPageTransitionsBuilder()},
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: AppSurfaces.card(colors),
        shape: rounded,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: radius),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minimumSize,
          shape: rounded,
          animationDuration: AppMotion.short,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minimumSize,
          shape: rounded,
          animationDuration: AppMotion.short,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(animationDuration: AppMotion.short),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppSurfaces.card(colors),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(shape: rounded),
      dialogTheme: DialogThemeData(shape: rounded),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.radius),
          ),
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(AppIcons.arrowBack),
        closeButtonIconBuilder: (_) => const Icon(AppIcons.close),
      ),
      chipTheme: const ChipThemeData(shape: StadiumBorder()),
    );
  }

  /// docs/05 "Tipografi". Fontta yalnızca 400, 600 ve 700 vardır.
  static final TextTheme _textTheme = TextTheme(
    headlineLarge: _style(
      36,
      44,
      FontWeight.w700,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    headlineMedium: _style(28, 36, FontWeight.w700).copyWith(
      // Rakamlar aynı genişlikte: sayı artarken kart titremez.
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    titleLarge: _style(22, 28, FontWeight.w700),
    titleMedium: _style(16, 24, FontWeight.w600),
    titleSmall: _style(14, 20, FontWeight.w600),
    bodyLarge: _style(16, 24, FontWeight.w400),
    bodyMedium: _style(14, 20, FontWeight.w400),
    bodySmall: _style(12, 16, FontWeight.w400),
    labelLarge: _style(14, 20, FontWeight.w600),
    labelMedium: _style(12, 16, FontWeight.w600),
    labelSmall: _style(11, 16, FontWeight.w600),
  );

  static TextStyle _style(double size, double line, FontWeight weight) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        height: line / size,
        fontWeight: weight,
        letterSpacing: 0,
      );
}
