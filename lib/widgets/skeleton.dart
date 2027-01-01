import 'package:flutter/material.dart';

import '../core/app_motion.dart';
import '../core/app_theme.dart';
import 'centered_content.dart';

/// İskelet kutularının üzerinden geçen ışık. Bir ekranda tek [AnimationController] vardır:
/// kutular kendileri canlanmaz, hepsi bu sarmalayıcının içindedir (NFR-13).
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({super.key, required this.child});

  final Widget child;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Yükleniyor',
      liveRegion: true,
      excludeSemantics: true,
      child: still
          ? widget.child
          : AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: _shader,
                child: child,
              ),
              child: widget.child,
            ),
    );
  }

  Shader _shader(Rect bounds) {
    final glow = Theme.of(context).colorScheme.surfaceBright;
    final center = -1 + 3 * _controller.value;
    return LinearGradient(
      begin: Alignment(center - 1, 0),
      end: Alignment(center + 1, 0),
      colors: [
        glow.withValues(alpha: 0),
        glow.withValues(alpha: 0.6),
        glow.withValues(alpha: 0),
      ],
    ).createShader(bounds);
  }
}

/// İskeletin tek kutusu; satır yüksekliği yazınınkine yakındır.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = AppSizes.lg,
    this.widthFactor,
    this.color,
  });

  /// Liste ve detayda modül rozetinin yeri.
  const SkeletonBox.badge({super.key})
    : width = AppSizes.badge,
      height = AppSizes.badge,
      widthFactor = null,
      color = null;

  final double? width;
  final double height;

  /// Verilirse genişlik, bulunduğu yerin bu oranıdır.
  final double? widthFactor;

  /// Verilmezse yüzey tonu.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSizes.sm),
      ),
    );
    return widthFactor == null
        ? box
        : FractionallySizedBox(
            widthFactor: widthFactor,
            alignment: Alignment.centerLeft,
            child: box,
          );
  }
}

/// Liste yüklenirken: rozet, iki satır yazı ve etiket yeri.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.rows = 8});

  final int rows;

  @override
  Widget build(BuildContext context) => _SkeletonPage(
    children: [
      for (var i = 0; i < rows; i++)
        const Row(
          spacing: AppSizes.row,
          children: [
            SkeletonBox.badge(),
            Expanded(
              child: Column(
                spacing: AppSizes.sm,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(widthFactor: 0.7),
                  SkeletonBox(widthFactor: 0.4),
                ],
              ),
            ),
            SkeletonBox(width: AppSizes.minTouchTarget, height: AppSizes.xl),
          ],
        ),
    ],
  );
}

/// Detay yüklenirken: başlık ve bölüm kartlarının yeri.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key, this.sections = 3, this.badge});

  final int sections;

  /// Listeden gelen ikon kutusu; Hero'nun hedefi detay yüklenmeden hazır olsun.
  final Widget? badge;

  @override
  Widget build(BuildContext context) => _SkeletonPage(
    children: [
      Row(
        spacing: AppSizes.lg,
        children: [
          badge ?? const SkeletonBox.badge(),
          const Expanded(
            child: SkeletonBox(widthFactor: 0.6, height: AppSizes.xl),
          ),
        ],
      ),
      for (var i = 0; i < sections; i++)
        const Column(
          spacing: AppSizes.sm,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(widthFactor: 0.3),
            SkeletonBox(widthFactor: 1),
            SkeletonBox(widthFactor: 0.9),
            SkeletonBox(widthFactor: 0.6),
          ],
        ),
    ],
  );
}

/// Kısa ekranda taşmaz: sığmayan kutular kesilir, parmakla kaydırılmaz.
class _SkeletonPage extends StatelessWidget {
  const _SkeletonPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    child: CenteredContent(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: AppSkeleton(
          child: Column(spacing: AppSizes.xl, children: children),
        ),
      ),
    ),
  );
}
