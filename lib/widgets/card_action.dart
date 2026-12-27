import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Kartın son satırındaki yazı düğmesi ([SectionCard.footer]): "Cihaz detayını aç", "Tekrar dene".
/// 48 dp'lik dokunma alanı kartın alt boşluğuna yayılır; yazının altındaki boşluk diğer kartlarla
/// aynı kalır.
class CardAction extends StatelessWidget {
  const CardAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.iconAlignment = IconAlignment.end,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final IconAlignment iconAlignment;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.fromLTRB(
          AppSizes.lg,
          AppSizes.sm + AppSizes.xs,
          AppSizes.lg,
          AppSizes.lg,
        ),
        minimumSize: const Size(0, AppSizes.minTouchTarget),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(AppSizes.radius),
          ),
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      iconAlignment: iconAlignment,
      label: Text(label),
    ),
  );
}
