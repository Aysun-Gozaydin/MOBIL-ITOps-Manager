import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_icons.dart';
import '../core/app_theme.dart';

/// Boş, hata ve tanıtım görünümlerinin çizimleri.
enum IllustrationKind {
  /// Ortasında ekranın kendi ikonu olan boş kart.
  empty,
  noResults,
  offline,
  error,
  waking,
  introAssets,
  introTickets,
  introRoles,
}

/// İnce çizgili çizimler; hepsi kodla çizilir, dışarıdan görsel kullanılmaz (K21).
/// Bilgi taşımaz, ekran okuyucu atlar.
class AppIllustration extends StatelessWidget {
  const AppIllustration({
    super.key,
    required this.kind,
    this.icon,
    this.module = AppModule.general,
    this.isError = false,
    this.size = AppSizes.illustration,
  });

  final IllustrationKind kind;

  /// Yalnızca [IllustrationKind.empty] çiziminde kullanılır.
  final IconData? icon;
  final AppModule module;
  final bool isError;
  final double size;

  /// Şekillerin içi: nötr, düşük doygunluklu yüzey tonu.
  static Color fillOf(ColorScheme colors) => AppSurfaces.card(colors);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isProblem =
        isError ||
        kind == IllustrationKind.error ||
        kind == IllustrationKind.offline;
    final accent = isProblem
        ? colors.error
        : context.moduleColors(module).accent;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: IllustrationPainter(
            kind: kind,
            line: colors.onSurfaceVariant,
            accent: accent,
            fill: fillOf(colors),
          ),
          child: kind == IllustrationKind.empty
              ? Center(
                  child: Icon(
                    icon ?? AppIcons.inbox,
                    size: AppSizes.xxxl,
                    color: accent,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Şekiller 144 birimlik alanda tanımlıdır ve verilen alana ölçeklenir.
class IllustrationPainter extends CustomPainter {
  IllustrationPainter({
    required this.kind,
    required this.line,
    required this.accent,
    required this.fill,
  });

  final IllustrationKind kind;
  final Color line;
  final Color accent;
  final Color fill;

  Paint _stroke(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = AppSizes.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  late final Paint _line = _stroke(line);
  late final Paint _accent = _stroke(accent);
  late final Paint _faint = _stroke(line.withValues(alpha: 0.4));
  late final Paint _fill = Paint()..color = fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 144, size.height / 144);
    _sparkles(canvas);
    switch (kind) {
      case IllustrationKind.empty:
        _box(canvas, const Rect.fromLTWH(48, 26, 68, 76), _faint);
        _box(canvas, const Rect.fromLTWH(32, 36, 80, 80), _line);
      case IllustrationKind.noResults:
        _noResults(canvas);
      case IllustrationKind.offline:
        _cloud(canvas, const Offset(72, 74));
        canvas.drawLine(const Offset(42, 108), const Offset(102, 38), _accent);
      case IllustrationKind.error:
        _error(canvas);
      case IllustrationKind.waking:
        _moon(canvas);
        _cloud(canvas, const Offset(66, 82));
      case IllustrationKind.introAssets:
        _devices(canvas);
      case IllustrationKind.introTickets:
        _tickets(canvas);
      case IllustrationKind.introRoles:
        _roles(canvas);
    }
  }

  void _shape(Canvas canvas, Path path, Paint paint) => canvas
    ..drawPath(path, _fill)
    ..drawPath(path, paint);

  void _box(Canvas canvas, Rect rect, Paint paint, {double radius = 12}) =>
      _shape(
        canvas,
        Path()
          ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
        paint,
      );

  /// Çizimlerin ortak imzası: iki küçük artı ve bir halka.
  void _sparkles(Canvas canvas) {
    void plus(Offset c, double r) => canvas
      ..drawLine(c - Offset(r, 0), c + Offset(r, 0), _faint)
      ..drawLine(c - Offset(0, r), c + Offset(0, r), _faint);
    plus(const Offset(20, 30), 4);
    plus(const Offset(128, 104), 4);
    canvas.drawCircle(const Offset(126, 26), 3, _faint);
  }

  void _cloud(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(-26, 20)
      ..arcToPoint(const Offset(-24, -8), radius: const Radius.circular(14))
      ..arcToPoint(const Offset(18, -12), radius: const Radius.circular(22))
      ..arcToPoint(const Offset(24, 20), radius: const Radius.circular(16))
      ..close();
    _shape(canvas, path.shift(center), _line);
  }

  void _moon(Canvas canvas) {
    final path = Path()
      ..moveTo(98, 28)
      ..arcToPoint(
        const Offset(116, 60),
        radius: const Radius.circular(19),
        largeArc: true,
        clockwise: false,
      )
      ..arcToPoint(const Offset(98, 28), radius: const Radius.circular(24))
      ..close();
    _shape(canvas, path, _accent);
  }

  void _noResults(Canvas canvas) {
    for (final (y, end) in [(40.0, 118.0), (60.0, 104.0), (80.0, 112.0)]) {
      canvas.drawLine(Offset(30, y), Offset(end, y), _faint);
    }
    final lens = Path()
      ..addOval(Rect.fromCircle(center: const Offset(66, 66), radius: 28));
    _shape(canvas, lens, _line);
    canvas
      ..drawLine(const Offset(87, 87), const Offset(108, 108), _line)
      ..drawLine(const Offset(57, 57), const Offset(75, 75), _accent)
      ..drawLine(const Offset(75, 57), const Offset(57, 75), _accent);
  }

  void _error(Canvas canvas) {
    _box(canvas, const Rect.fromLTWH(26, 34, 84, 66), _line);
    canvas
      ..drawLine(const Offset(26, 50), const Offset(110, 50), _line)
      ..drawCircle(const Offset(36, 42), 1, _line)
      ..drawCircle(const Offset(44, 42), 1, _line)
      ..drawLine(const Offset(38, 64), const Offset(70, 64), _faint)
      ..drawLine(const Offset(38, 76), const Offset(60, 76), _faint);
    final triangle = Path()
      ..moveTo(96, 68)
      ..lineTo(120, 112)
      ..lineTo(72, 112)
      ..close();
    _shape(canvas, triangle, _accent);
    canvas
      ..drawLine(const Offset(96, 84), const Offset(96, 97), _accent)
      ..drawCircle(const Offset(96, 104), 0.5, _accent);
  }

  void _devices(Canvas canvas) {
    _box(canvas, const Rect.fromLTWH(24, 38, 80, 54), _line, radius: 8);
    canvas
      ..drawLine(const Offset(14, 102), const Offset(88, 102), _line)
      ..drawLine(const Offset(38, 56), const Offset(68, 56), _faint)
      ..drawLine(const Offset(38, 68), const Offset(58, 68), _faint);
    _box(canvas, const Rect.fromLTWH(88, 56, 36, 60), _line, radius: 8);
    // Telefondaki okutma köşeleri.
    for (final turn in [0, 1, 2, 3]) {
      canvas
        ..save()
        ..translate(106, 84)
        ..rotate(turn * math.pi / 2)
        ..drawPath(
          Path()
            ..moveTo(-10, -4)
            ..lineTo(-10, -10)
            ..lineTo(-4, -10),
          _accent,
        )
        ..restore();
    }
  }

  void _tickets(Canvas canvas) {
    const notch = Radius.circular(8);
    final ticket = Path()
      ..moveTo(24, 58)
      ..lineTo(112, 58)
      ..lineTo(112, 74)
      ..arcToPoint(const Offset(112, 90), radius: notch, clockwise: false)
      ..lineTo(112, 106)
      ..lineTo(24, 106)
      ..lineTo(24, 90)
      ..arcToPoint(const Offset(24, 74), radius: notch, clockwise: false)
      ..close();
    _shape(canvas, ticket, _line);
    canvas
      ..drawLine(const Offset(44, 76), const Offset(80, 76), _faint)
      ..drawLine(const Offset(44, 90), const Offset(66, 90), _faint);
    final bubble = Path()
      ..moveTo(84, 28)
      ..lineTo(116, 28)
      ..arcToPoint(const Offset(124, 36), radius: notch)
      ..lineTo(124, 52)
      ..arcToPoint(const Offset(116, 60), radius: notch)
      ..lineTo(98, 60)
      ..lineTo(88, 70)
      ..lineTo(88, 60)
      ..lineTo(84, 60)
      ..arcToPoint(const Offset(76, 52), radius: notch)
      ..lineTo(76, 36)
      ..arcToPoint(const Offset(84, 28), radius: notch)
      ..close();
    _shape(canvas, bubble, _accent);
    canvas
      ..drawLine(const Offset(88, 40), const Offset(112, 40), _accent)
      ..drawLine(const Offset(88, 49), const Offset(104, 49), _accent);
  }

  void _roles(Canvas canvas) {
    void person(double x, double y, double r, Paint paint) {
      final body = Path()
        ..moveTo(x - r * 1.8, y + r * 3.4)
        ..arcToPoint(
          Offset(x + r * 1.8, y + r * 3.4),
          radius: Radius.circular(r * 1.8),
        )
        ..close();
      _shape(canvas, body, paint);
      _shape(
        canvas,
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
        paint,
      );
    }

    person(38, 58, 10, _faint);
    person(106, 58, 10, _faint);
    person(72, 50, 14, _line);
    final shield = Path()
      ..moveTo(94, 78)
      ..lineTo(110, 84)
      ..lineTo(110, 98)
      ..quadraticBezierTo(108, 112, 94, 118)
      ..quadraticBezierTo(80, 112, 78, 98)
      ..lineTo(78, 84)
      ..close();
    _shape(canvas, shield, _accent);
    canvas.drawPath(
      Path()
        ..moveTo(87, 98)
        ..lineTo(92, 103)
        ..lineTo(102, 92),
      _accent,
    );
  }

  @override
  bool shouldRepaint(IllustrationPainter old) =>
      old.kind != kind ||
      old.line != line ||
      old.accent != accent ||
      old.fill != fill;
}
