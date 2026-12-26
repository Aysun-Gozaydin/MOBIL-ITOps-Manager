import 'package:flutter/material.dart';

/// Hareket süreleri (docs/05 "Hareket", NFR-12). Ekranda süre yazılmaz.
abstract final class AppMotion {
  /// Seçim, çip, renk değişimi.
  static const Duration short = Duration(milliseconds: 200);

  /// Sayfa geçişi, Hero, alttan açılan panel.
  static const Duration medium = Duration(milliseconds: 300);

  /// Sayının artması.
  static const Duration long = Duration(milliseconds: 350);

  /// İskeletin ışık döngüsü; geçiş değildir.
  static const Duration shimmer = Duration(milliseconds: 1200);

  /// "Geri al" düğmesinin ekranda kaldığı süre; animasyon değildir.
  static const Duration undoWindow = Duration(seconds: 6);

  static const Curve curve = Curves.easeOutCubic;

  /// Telefonda "animasyonları kaldır" açıksa sıfır, değilse [duration].
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Android'in varsayılan sayfa geçişi, 450 ms yerine 300 ms (NFR-12).
/// Geri hareketinin önizlemesi korunur.
class AppPageTransitionsBuilder extends PredictiveBackPageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  // Rota süreyi context olmadan sorar; ayar bu yüzden binding'den okunur.
  @override
  Duration get transitionDuration => WidgetsBinding.instance.disableAnimations
      ? Duration.zero
      : AppMotion.medium;
}
