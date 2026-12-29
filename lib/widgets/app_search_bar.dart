import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/app_theme.dart';
import 'pressable.dart';

/// Uygulamanın tek arama çubuğu: tam yuvarlak; açık temada gölgeli, koyuda yüzey tonlu (docs/05).
///
/// [AppSearchBar.link] yazı almaz, dokununca arama ekranını açar (ana sayfa, FR-72).
/// [AppSearchBar.field] içine yazılır (liste ekranları ve Yardım).
class AppSearchBar extends StatelessWidget {
  const AppSearchBar.link({
    super.key,
    required this.hint,
    required VoidCallback this.onTap,
    this.trailing,
  }) : controller = null,
       onChanged = null,
       focusNode = null,
       helper = null,
       isEnabled = true;

  const AppSearchBar.field({
    super.key,
    required this.hint,
    required TextEditingController this.controller,
    required ValueChanged<String> this.onChanged,
    this.focusNode,
    this.helper,
    this.isEnabled = true,
  }) : onTap = null,
       trailing = null;

  final String hint;
  final VoidCallback? onTap;

  /// Sağdaki ikinci işlem (ana sayfada QR okutma).
  final Widget? trailing;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  /// Çubuğun altında, hangi alanlarda arandığı.
  final String? helper;

  /// Kapalıyken yazılmaz ve [helper] gösterilmez (internet yokken, FR-63).
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) {
      return _Surface(
        onTap: onTap,
        trailing: trailing,
        child: Text(
          hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _hintStyle(context),
        ),
      );
    }
    final helper = this.helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        _Field(
          hint: hint,
          controller: controller,
          onChanged: onChanged!,
          focusNode: focusNode,
          isEnabled: isEnabled,
        ),
        if (helper != null && isEnabled)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
            child: Text(
              helper,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  static TextStyle? _hintStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
  }
}

class _Field extends StatefulWidget {
  const _Field({
    required this.hint,
    required this.controller,
    required this.onChanged,
    required this.focusNode,
    required this.isEnabled,
  });

  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;
  final bool isEnabled;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _ownFocus = FocusNode();

  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  /// Tek satırı 48 dp'lik dokunma alanına tamamlar; büyük yazıda satır zaten yüksektir.
  double _touchPadding(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge!;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return math.max(0, (AppSizes.minTouchTarget - line) / 2);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, _focus]),
    builder: (context, _) => _Surface(
      isFocused: _focus.hasFocus,
      isEnabled: widget.isEnabled,
      trailing: widget.controller.text.isEmpty || !widget.isEnabled
          ? null
          : IconButton(
              tooltip: 'Aramayı temizle',
              onPressed: () {
                widget.controller.clear();
                widget.onChanged('');
              },
              icon: const Icon(AppIcons.close),
            ),
      // İpucu yazılınca kaybolur; alanın adı ekran okuyucuda kalır. Boşken ipucu zaten okunur.
      child: Semantics(
        label: widget.controller.text.isEmpty ? null : widget.hint,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          enabled: widget.isEnabled,
          onChanged: widget.onChanged,
          textInputAction: TextInputAction.search,
          decoration:
              InputDecoration.collapsed(
                hintText: widget.hint,
                hintStyle: AppSearchBar._hintStyle(context),
              ).copyWith(
                contentPadding: EdgeInsets.symmetric(
                  vertical: _touchPadding(context),
                ),
              ),
        ),
      ),
    ),
  );
}

/// Çubuğun yüzeyi; iki kullanım da aynı görünür.
class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    this.trailing,
    this.onTap,
    this.isFocused = false,
    this.isEnabled = true,
  });

  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Yazılan çubuk ana renkte ince bir çerçeve alır; gölge tek başına belli etmez.
  final bool isFocused;

  /// Kapalı çubuk gri ve gölgesizdir; yazısı okunur kalır (NFR-11).
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLight = colors.brightness == Brightness.light;
    final radius = BorderRadius.circular(AppSizes.searchBar / 2);
    return Pressable(
      onTap: onTap,
      color: isLight && isEnabled
          ? colors.surfaceContainerLowest
          : colors.surfaceContainerHighest,
      shadows: isLight && isEnabled ? AppShadows.search : const [],
      borderRadius: radius,
      child: Container(
        height: AppSizes.searchBar,
        // Çerçeve her zaman ağaçtadır; odakla eklenip çıksaydı yazı alanı yeniden kurulur, klavye kapanırdı.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: isFocused ? colors.primary : Colors.transparent,
            width: AppSizes.stroke,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: AppSizes.lg),
            Icon(AppIcons.search, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSizes.sm),
            Expanded(child: child),
            ?trailing,
            SizedBox(width: trailing == null ? AppSizes.lg : AppSizes.xs),
          ],
        ),
      ),
    );
  }
}
