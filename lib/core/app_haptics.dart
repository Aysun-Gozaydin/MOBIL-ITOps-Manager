import 'package:flutter/services.dart';

/// Dokunma geri bildirimi. Başka yerde `HapticFeedback` çağrılmaz (docs/modules/design-system.md).
abstract final class AppHaptics {
  /// Filtre, sekme veya seçenek seçildi.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// İşlem başarıyla bitti.
  static Future<void> success() => HapticFeedback.lightImpact();

  /// Geri alınamaz işlem onaylandı.
  static Future<void> warning() => HapticFeedback.heavyImpact();
}
