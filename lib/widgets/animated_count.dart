import 'package:flutter/material.dart';

import '../core/app_motion.dart';

/// 0'dan hedefe sayan sayı; değer değişince eskisinden yenisine gider.
/// Ekran okuyucu ara değerleri değil, yalnızca son değeri okur.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value',
    excludeSemantics: true,
    child: TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: AppMotion.of(context, AppMotion.long),
      curve: AppMotion.curve,
      builder: (context, count, _) => Text('$count', style: style),
    ),
  );
}
