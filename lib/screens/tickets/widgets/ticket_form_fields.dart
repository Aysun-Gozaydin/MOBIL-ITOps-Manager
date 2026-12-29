import 'package:flutter/material.dart';

import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/enums.dart';

/// Talebin bağlı olduğu cihaz: seçilmemişse düğme, seçilmişse adı ve kaldırma düğmesi (FR-30).
class TicketAssetField extends StatelessWidget {
  const TicketAssetField({
    super.key,
    required this.label,
    required this.onPick,
    required this.onRemove,
  });

  /// Seçilen cihazın adı ve etiketi.
  final String? label;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label == null) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(AppIcons.add),
        label: const Text('Cihaz seç (isteğe bağlı)'),
      );
    }
    return Row(
      spacing: AppSizes.sm,
      children: [
        Expanded(child: Text(label)),
        IconButton(
          tooltip: 'Cihazı kaldır',
          onPressed: onRemove,
          icon: const Icon(AppIcons.close),
        ),
      ],
    );
  }
}

/// Başlığı olan tek seçimlik seçenekler: kategori ve öncelik.
class TicketChoices<T extends LabeledEnum> extends StatelessWidget {
  const TicketChoices({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.iconOf,
  });

  final String title;
  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final IconData Function(T)? iconOf;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSizes.sm,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        spacing: AppSizes.sm,
        children: [
          for (final option in options)
            ChoiceChip(
              // Seçili olanda ikonun yerini onay işareti alır; ikisi üst üste binmez.
              avatar: iconOf == null || option == selected
                  ? null
                  : Icon(iconOf!(option)),
              label: Text(option.label),
              selected: option == selected,
              onSelected: (_) => onSelected(option),
            ),
        ],
      ),
    ],
  );
}
