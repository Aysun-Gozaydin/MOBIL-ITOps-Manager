import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';

/// Boş, hata ve tanıtım görünümlerinin çizimleri.
enum IllustrationKind {
  empty(Icons.inbox_outlined, Icons.add),
  noResults(Icons.search, Icons.question_mark),
  offline(Icons.cloud_off_outlined, Icons.wifi_off),
  error(Icons.error_outline, Icons.refresh),
  waking(Icons.cloud_outlined, Icons.bedtime_outlined),
  introAssets(Icons.devices_outlined, Icons.qr_code_scanner),
  introTickets(Icons.confirmation_number_outlined, Icons.chat_bubble_outline),
  introRoles(Icons.group_outlined, Icons.verified_user_outlined);

  const IllustrationKind(this.icon, this.badge);

  final IconData icon;

  /// Köşedeki küçük ikon.
  final IconData badge;
}

/// Kodla çizilen şekiller ve Material ikonundan oluşur; dışarıdan görsel kullanılmaz.
/// Bilgi taşımaz, ekran okuyucu atlar.
class AppIllustration extends StatelessWidget {
  const AppIllustration({
    super.key,
    required this.kind,
    this.icon,
    this.module = AppModule.general,
  });

  final IllustrationKind kind;

  /// Verilirse çizimin ana ikonunun yerine geçer (örnek: cihaz listesi boşken cihaz ikonu).
  final IconData? icon;
  final AppModule module;

  bool get _isProblem =>
      kind == IllustrationKind.error || kind == IllustrationKind.offline;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = context.moduleColors(module);
    final (soft, strong, onStrong) = _isProblem
        ? (colors.errorContainer, colors.error, colors.onError)
        : (palette.container, palette.accent, palette.onAccent);

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AppSizes.illustration,
        child: CustomPaint(
          painter: _BackdropPainter(soft: soft, strong: strong),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.lg),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radius),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Icon(
                  icon ?? kind.icon,
                  size: AppSizes.xxxl,
                  color: strong,
                ),
              ),
              Align(
                alignment: const Alignment(0.7, 0.7),
                child: Container(
                  padding: const EdgeInsets.all(AppSizes.sm),
                  decoration: BoxDecoration(
                    color: strong,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.surface,
                      width: AppSizes.stroke,
                    ),
                  ),
                  child: Icon(
                    kind.badge,
                    size: AppSizes.iconSmall,
                    color: onStrong,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Arkadaki yumuşak daire, ince halka ve noktalar. Ölçüler alana oranlıdır.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.soft, required this.strong});

  final Color soft;
  final Color strong;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide;
    canvas.drawCircle(center, unit * 0.42, Paint()..color = soft);
    canvas.drawCircle(
      center,
      unit * 0.49,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.hairline
        ..color = strong.withValues(alpha: 0.3),
    );
    final dot = Paint()..color = strong.withValues(alpha: 0.6);
    canvas.drawCircle(center + Offset(-unit * 0.40, -unit * 0.28), 4, dot);
    canvas.drawCircle(center + Offset(unit * 0.34, -unit * 0.35), 3, dot);
    canvas.drawCircle(center + Offset(-unit * 0.31, unit * 0.38), 3, dot);
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.soft != soft || old.strong != strong;
}
