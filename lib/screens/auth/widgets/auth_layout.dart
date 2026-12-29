import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_info.dart';
import '../../../core/app_theme.dart';
import '../../../widgets/app_mark.dart';
import '../../../widgets/centered_content.dart';
import '../../../widgets/gradient_header.dart';
import '../../../widgets/titleless_page.dart';

/// Giriş ve kayıt ekranlarının düzeni: üstte büyük marka alanı, altında form.
/// Marka alanı boş yeri doldurur. Klavye açılınca veya ekran yatayken tek satıra iner,
/// böylece form kaydırmadan görünür.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.pageName,
    required this.welcome,
    required this.children,
    this.showsBack = false,
  });

  final String pageName;
  final String welcome;
  final List<Widget> children;
  final bool showsBack;

  @override
  Widget build(BuildContext context) => TitlelessPage(
    name: pageName,
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Yazı büyütülünce sınır da büyür, içerik taşmaz. Oran gövde yazısından alınır.
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final isCompact = constraints.maxHeight < AppSizes.compactHeight;
        final brand = isCompact
            ? GradientHeader(
                title: AppInfo.name,
                leading: showsBack
                    ? const _BackButton()
                    : const AppMark(
                        color: ModulePalette.onGradient,
                        size: AppSizes.badge,
                      ),
              )
            : _Brand(welcome: welcome, showsBack: showsBack);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: CenteredContent(
            maxWidth: AppSizes.maxFormWidth,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 2 * AppSizes.screenPadding)
                    .clamp(0, double.infinity),
              ),
              child: IntrinsicHeight(
                child: Column(
                  mainAxisAlignment: isCompact
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.lg,
                  children: [
                    Flexible(
                      flex: isCompact ? 0 : 1,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              AppSizes.maxBrandHeight * math.max(1, textScale),
                        ),
                        child: brand,
                      ),
                    ),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Ortada logo, uygulama adı ve karşılama cümlesi.
class _Brand extends StatelessWidget {
  const _Brand({required this.welcome, required this.showsBack});

  final String welcome;
  final bool showsBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const color = ModulePalette.onGradient;
    return GradientSurface(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Verilen yüksekliği doldurur, içeriği ortalar.
          Align(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.lg,
                vertical: AppSizes.xl,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppMark(color: color),
                  const SizedBox(height: AppSizes.lg),
                  Text(
                    AppInfo.name,
                    textAlign: TextAlign.center,
                    style: text.headlineMedium?.copyWith(color: color),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    welcome,
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
          if (showsBack)
            const Positioned(
              left: AppSizes.xs,
              top: AppSizes.xs,
              child: _BackButton(),
            ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) =>
      const BackButton(color: ModulePalette.onGradient);
}
