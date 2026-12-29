import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import 'app_sheet.dart';

/// Tek seçimli filtre; seçenekler alttan açılan panelde. Seçiliyken değeri üstünde yazar ve çarpıyla kaldırılır.
class FilterMenu<T extends Object> extends StatelessWidget {
  const FilterMenu({
    super.key,
    required this.name,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.detailOf,
    this.isEnabled = true,
  });

  final String name;
  final T? value;
  final List<T> options;
  final String Function(T) labelOf;

  /// Seçenek panelinde adın altındaki açıklama; çipte yazmaz.
  final String? Function(T)? detailOf;
  final ValueChanged<T?> onChanged;

  /// Kapalıyken değeri görünür ama değiştirilemez (internet yokken, FR-63).
  final bool isEnabled;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showOptionSheet<T>(
      context: context,
      title: name,
      options: options,
      current: value,
      labelOf: labelOf,
      detailOf: detailOf,
    );
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final selected = value;
    return InputChip(
      label: Text(selected == null ? name : '$name: ${labelOf(selected)}'),
      avatar: selected == null ? const Icon(AppIcons.filterList) : null,
      selected: selected != null,
      showCheckmark: false,
      isEnabled: isEnabled,
      onPressed: () => _choose(context),
      onDeleted: selected == null || !isEnabled ? null : () => onChanged(null),
      deleteButtonTooltipMessage: '$name filtresini kaldır',
    );
  }
}
