import 'package:flutter/material.dart';

import '../models/enums.dart';
import 'app_icons.dart';
import 'permissions.dart';

/// Kendi vurgu rengi olan modüller (docs/05 "Modül renkleri").
enum AppModule {
  general,
  assets,
  tickets,
  assignments,
  maintenance,
  reports,
  management;

  /// Bölümün modülü. Ekran rengini kendisi seçmez, bölümünden alır.
  static AppModule of(AppSection section) => switch (section) {
    AppSection.assets => assets,
    AppSection.tickets => tickets,
    AppSection.assignments => assignments,
    AppSection.maintenance => maintenance,
    AppSection.reports => reports,
    AppSection.users ||
    AppSection.categories ||
    AppSection.departments ||
    AppSection.audit => management,
    AppSection.home ||
    AppSection.notifications ||
    AppSection.more ||
    AppSection.profile ||
    AppSection.settings ||
    AppSection.help ||
    AppSection.about => general,
  };
}

/// Bir modülün renkleri. Kontrastları `test/core/app_theme_test.dart` denetler (NFR-11).
class ModulePalette {
  const ModulePalette({
    required this.accent,
    required this.onAccent,
    required this.container,
    required this.onContainer,
    required this.gradient,
  });

  final Color accent;
  final Color onAccent;

  /// Yumuşak zemin ve üzerindeki yazı / ikon.
  final Color container;
  final Color onContainer;

  /// Dolgulu ikon: (zemin, ikon).
  (Color, Color) get filled => (accent, onAccent);

  /// Kart yüzeyinin modül rengine çalan tonu (ana sayfadaki sayı kartı).
  Color tint(Color surface, Brightness brightness) => Color.alphaBlend(
    container.withValues(alpha: brightness == Brightness.light ? 0.7 : 0.4),
    surface,
  );

  /// Başlık kartının geçişi; iki temada aynıdır.
  final List<Color> gradient;

  /// Gradyan üzerindeki yazı.
  static const Color onGradient = Colors.white;
}

/// Modül renklerini temaya ekler. Ekranda `context.moduleColors(...)` ile okunur.
class ModuleColors extends ThemeExtension<ModuleColors> {
  const ModuleColors._(this._palettes);

  factory ModuleColors(Brightness brightness) =>
      brightness == Brightness.light ? _light : _dark;

  final Map<AppModule, ModulePalette> _palettes;

  ModulePalette of(AppModule module) => _palettes[module]!;

  static const _generalGradient = [Color(0xFF283593), Color(0xFF3949AB)];
  static const _assetsGradient = [Color(0xFF1565C0), Color(0xFF0D47A1)];
  static const _ticketsGradient = [Color(0xFF7B1FA2), Color(0xFF4A148C)];
  static const _assignmentsGradient = [Color(0xFF00695C), Color(0xFF004D40)];
  static const _maintenanceGradient = [Color(0xFF8D4B00), Color(0xFF663600)];
  static const _reportsGradient = [Color(0xFFAD1457), Color(0xFF7D0C3D)];
  static const _managementGradient = [Color(0xFF455A64), Color(0xFF263238)];

  static const _light = ModuleColors._({
    AppModule.general: ModulePalette(
      accent: Color(0xFF283593),
      onAccent: Colors.white,
      container: Color(0xFFDFE0FF),
      onContainer: Color(0xFF3B4279),
      gradient: _generalGradient,
    ),
    AppModule.assets: ModulePalette(
      accent: Color(0xFF0F56A8),
      onAccent: Colors.white,
      container: Color(0xFFD6E4FF),
      onContainer: Color(0xFF0B3C7A),
      gradient: _assetsGradient,
    ),
    AppModule.tickets: ModulePalette(
      accent: Color(0xFF7B1FA2),
      onAccent: Colors.white,
      container: Color(0xFFF3DDFB),
      onContainer: Color(0xFF551472),
      gradient: _ticketsGradient,
    ),
    AppModule.assignments: ModulePalette(
      accent: Color(0xFF00695C),
      onAccent: Colors.white,
      container: Color(0xFFCDEDE7),
      onContainer: Color(0xFF004D43),
      gradient: _assignmentsGradient,
    ),
    AppModule.maintenance: ModulePalette(
      accent: Color(0xFF8D4B00),
      onAccent: Colors.white,
      container: Color(0xFFFFE2C7),
      onContainer: Color(0xFF663600),
      gradient: _maintenanceGradient,
    ),
    AppModule.reports: ModulePalette(
      accent: Color(0xFFAD1457),
      onAccent: Colors.white,
      container: Color(0xFFFFD9E5),
      onContainer: Color(0xFF7D0C3D),
      gradient: _reportsGradient,
    ),
    AppModule.management: ModulePalette(
      accent: Color(0xFF455A64),
      onAccent: Colors.white,
      container: Color(0xFFDCE5EA),
      onContainer: Color(0xFF2C3C44),
      gradient: _managementGradient,
    ),
  });

  static const _dark = ModuleColors._({
    AppModule.general: ModulePalette(
      accent: Color(0xFFBCC2FF),
      onAccent: Color(0xFF242B61),
      container: Color(0xFF3B4279),
      onContainer: Color(0xFFDFE0FF),
      gradient: _generalGradient,
    ),
    AppModule.assets: ModulePalette(
      accent: Color(0xFFA6C8FF),
      onAccent: Color(0xFF00315F),
      container: Color(0xFF12457F),
      onContainer: Color(0xFFD6E4FF),
      gradient: _assetsGradient,
    ),
    AppModule.tickets: ModulePalette(
      accent: Color(0xFFE5B5F7),
      onAccent: Color(0xFF43105C),
      container: Color(0xFF5D2478),
      onContainer: Color(0xFFF3DDFB),
      gradient: _ticketsGradient,
    ),
    AppModule.assignments: ModulePalette(
      accent: Color(0xFF84D5C8),
      onAccent: Color(0xFF00372F),
      container: Color(0xFF005047),
      onContainer: Color(0xFFCDEDE7),
      gradient: _assignmentsGradient,
    ),
    AppModule.maintenance: ModulePalette(
      accent: Color(0xFFFFB871),
      onAccent: Color(0xFF4A2800),
      container: Color(0xFF693C00),
      onContainer: Color(0xFFFFE2C7),
      gradient: _maintenanceGradient,
    ),
    AppModule.reports: ModulePalette(
      accent: Color(0xFFFFB0C9),
      onAccent: Color(0xFF5E0A2F),
      container: Color(0xFF7F1D45),
      onContainer: Color(0xFFFFD9E5),
      gradient: _reportsGradient,
    ),
    AppModule.management: ModulePalette(
      accent: Color(0xFFB4C9D4),
      onAccent: Color(0xFF1F333C),
      container: Color(0xFF364A54),
      onContainer: Color(0xFFDCE5EA),
      gradient: _managementGradient,
    ),
  });

  @override
  ModuleColors copyWith() => this;

  @override
  ModuleColors lerp(ModuleColors? other, double t) =>
      t < 0.5 ? this : other ?? this;
}

extension ModuleColorsContext on BuildContext {
  ModulePalette moduleColors(AppModule module) =>
      Theme.of(this).extension<ModuleColors>()!.of(module);
}

/// Grafik serilerinin renkleri (docs/modules/reporting.md "Renkler"). İkisi renk körlüğünde de
/// ayrılır; kart yüzeyine kontrastları `test/core/app_theme_test.dart` denetler.
class ChartColors extends ThemeExtension<ChartColors> {
  const ChartColors._(this.first, this.second);

  factory ChartColors(Brightness brightness) =>
      brightness == Brightness.light ? _light : _dark;

  static const _light = ChartColors._(Color(0xFFAD1457), Color(0xFF0F56A8));
  static const _dark = ChartColors._(Color(0xFFE0628F), Color(0xFF3D8BD9));

  /// Tek seri veya birinci seri.
  final Color first;
  final Color second;

  @override
  ChartColors copyWith() => this;

  @override
  ChartColors lerp(ChartColors? other, double t) =>
      t < 0.5 ? this : other ?? this;
}

extension ChartColorsContext on BuildContext {
  ChartColors get chartColors => Theme.of(this).extension<ChartColors>()!;
}

/// Cihaz türünün ikonu ve renkleri (docs/05 "Cihaz türü renkleri").
extension SpecTypeStyle on SpecType {
  IconData get icon => switch (this) {
    SpecType.computer => AppIcons.computer,
    SpecType.network => AppIcons.router,
    SpecType.monitor => AppIcons.monitor,
    SpecType.printer => AppIcons.print,
    SpecType.none => AppIcons.devices,
  };

  /// (zemin, ikon)
  (Color, Color) colors(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    return switch (this) {
      SpecType.computer =>
        isLight
            ? (const Color(0xFFD6E4FF), const Color(0xFF0B3C7A))
            : (const Color(0xFF12457F), const Color(0xFFD6E4FF)),
      SpecType.network =>
        isLight
            ? (const Color(0xFFC9EEF5), const Color(0xFF00424F))
            : (const Color(0xFF00505F), const Color(0xFFC9EEF5)),
      SpecType.monitor =>
        isLight
            ? (const Color(0xFFE6DEFF), const Color(0xFF43307A))
            : (const Color(0xFF53418C), const Color(0xFFE6DEFF)),
      SpecType.printer =>
        isLight
            ? (const Color(0xFFDDEBC8), const Color(0xFF304A12))
            : (const Color(0xFF3E5A1C), const Color(0xFFDDEBC8)),
      SpecType.none =>
        isLight
            ? (const Color(0xFFE4E1E9), const Color(0xFF46464F))
            : (const Color(0xFF34343A), const Color(0xFFC7C5D0)),
    };
  }
}

/// Cihaz listesindeki dolgulu ikon. Bilgisayar modülün rengindedir, diğer türler kendi renginde kalır.
extension SpecTypeFilled on SpecType {
  (Color, Color) filledColors(BuildContext context) {
    if (this == SpecType.computer) {
      return context.moduleColors(AppModule.assets).filled;
    }
    final (soft, strong) = colors(Theme.of(context).brightness);
    return (strong, soft);
  }
}

/// Talep kategorisinin ikonu; rengi talepler modülünündür.
extension TicketCategoryStyle on TicketCategory {
  IconData get icon => switch (this) {
    TicketCategory.hardware => AppIcons.computer,
    TicketCategory.software => AppIcons.terminal,
    TicketCategory.network => AppIcons.router,
    TicketCategory.other => AppIcons.help,
  };
}

/// Durum etiketinin anlamı (docs/05 "Renkler" tablosu).
enum StatusTone { positive, active, warning, danger, neutral }

/// Durum etiketlerinin zemin ve yazı renkleri. Yeşil ve turuncu Material şemasında olmadığı için
/// temaya buradan eklenir; ekranda renk kodu yazılmaz.
class StatusColors extends ThemeExtension<StatusColors> {
  StatusColors(ColorScheme scheme)
    : this._({
        StatusTone.positive: _tone(const Color(0xFF2E7D32), scheme.brightness),
        StatusTone.active: (scheme.primaryContainer, scheme.onPrimaryContainer),
        StatusTone.warning: _tone(const Color(0xFFEF6C00), scheme.brightness),
        StatusTone.danger: (scheme.errorContainer, scheme.onErrorContainer),
        StatusTone.neutral: (
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
      });

  const StatusColors._(this._colors);

  final Map<StatusTone, (Color, Color)> _colors;

  /// (zemin, yazı)
  (Color, Color) of(StatusTone tone) => _colors[tone]!;

  static (Color, Color) _tone(Color seed, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return (scheme.primaryContainer, scheme.onPrimaryContainer);
  }

  @override
  StatusColors copyWith() => this;

  @override
  StatusColors lerp(StatusColors? other, double t) =>
      t < 0.5 ? this : other ?? this;
}
