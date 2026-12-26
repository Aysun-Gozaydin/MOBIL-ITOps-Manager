import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_motion.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/centered_content.dart';
import '../../widgets/titleless_page.dart';
import 'intro_pages.dart';

/// Üç sayfalık tanıtım (FR-68). İlk açılışta girişten önce bir kez, sonra Yardım'dan açılır.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _current = 0;

  bool get _isLast => _current == introPages.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    final duration = AppMotion.of(context, AppMotion.medium);
    // Süresi sıfır olan geçiş kabul edilmez; animasyonlar kapalıysa atlanır.
    if (duration == Duration.zero) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page, duration: duration, curve: AppMotion.curve);
    }
  }

  void _finish() {
    final settings = context.read<SettingsProvider>();
    // Yardım'dan açıldıysa oraya döner; ilk açılışta girişe geçer.
    if (context.canPop()) {
      context.pop();
      unawaited(settings.markIntroSeen());
    } else {
      // Bellekteki değer hemen değiştiği için yönlendirme girişe izin verir.
      unawaited(settings.markIntroSeen());
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _current == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_current - 1);
      },
      child: Scaffold(
        body: TitlelessPage(
          name: 'Tanıtım',
          child: CenteredContent(
            maxWidth: AppSizes.maxFormWidth,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    // Son sayfada yeri korunur, çizim yukarı kaymaz.
                    child: Visibility(
                      visible: !_isLast,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: TextButton(
                        onPressed: _isLast ? null : _finish,
                        child: const Text('Atla'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (page) => setState(() => _current = page),
                      children: [
                        for (final page in introPages) _PageContent(page: page),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  _PageDots(current: _current),
                  const SizedBox(height: AppSizes.lg),
                  FilledButton(
                    onPressed: _isLast ? _finish : () => _goTo(_current + 1),
                    child: Text(_isLast ? 'Başla' : 'İleri'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yatay ekranda ve büyük yazıda kaydırılabilir.
class _PageContent extends StatelessWidget {
  const _PageContent({required this.page});

  final IntroPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, constraints.maxHeight),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIllustration(
                kind: page.illustration,
                module: page.module,
                size: AppSizes.illustrationLarge,
              ),
              const SizedBox(height: AppSizes.xxl),
              Semantics(
                header: true,
                child: Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                page.body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Sayfa ${current + 1} / ${introPages.length}',
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSizes.sm,
        children: [
          for (var i = 0; i < introPages.length; i++)
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.short),
              width: i == current ? AppSizes.xl : AppSizes.sm,
              height: AppSizes.sm,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: i == current ? colors.primary : colors.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}
