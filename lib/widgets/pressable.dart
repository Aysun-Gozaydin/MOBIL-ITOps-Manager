import 'package:flutter/material.dart';

import '../core/app_motion.dart';
import '../core/app_theme.dart';

/// Basınca %97'ye küçülen yüzey. Kart, satır ve hızlı işlemlerin ortak dokunma davranışıdır.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.shadows = const [],
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppSizes.radius),
    ),
  });

  final Widget child;

  /// Verilmezse yüzey dokunulmaz ve küçülmez.
  final VoidCallback? onTap;

  /// Verilmezse zemin saydamdır.
  final Color? color;
  final List<BoxShadow> shadows;
  final BorderRadius borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _isPressed ? AppSizes.pressedScale : 1,
    duration: AppMotion.of(context, AppMotion.short),
    curve: AppMotion.curve,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: widget.borderRadius,
        boxShadow: widget.shadows,
      ),
      child: Material(
        type: widget.color == null
            ? MaterialType.transparency
            : MaterialType.canvas,
        color: widget.color,
        borderRadius: widget.color == null ? null : widget.borderRadius,
        clipBehavior: widget.color == null ? Clip.none : Clip.antiAlias,
        child: widget.onTap == null
            ? widget.child
            // Ekran okuyucu dokunulabildiğini "düğme" diye söyler.
            : Semantics(
                button: true,
                child: InkWell(
                  onTap: widget.onTap,
                  borderRadius: widget.borderRadius,
                  // Kaydırma başlayınca InkWell basmayı kendisi bırakır.
                  onHighlightChanged: (value) =>
                      setState(() => _isPressed = value),
                  child: widget.child,
                ),
              ),
      ),
    ),
  );
}
