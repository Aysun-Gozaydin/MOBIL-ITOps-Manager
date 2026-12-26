import 'package:flutter/material.dart';

import '../core/app_haptics.dart';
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
  });

  final String name;
  final T? value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T?> onChanged;

  Future<void> _choose(BuildContext context) async {
    // Odak aramada kalırsa panel kapanınca klavye yeniden açılır.
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await showAppSheet<T>(
      context: context,
      title: name,
      builder: (context) => Column(
        children: [
          for (final option in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(labelOf(option)),
              selected: option == value,
              trailing: option == value ? const Icon(AppIcons.check) : null,
              onTap: () => Navigator.pop(context, option),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    AppHaptics.selection();
    onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final selected = value;
    return InputChip(
      label: Text(selected == null ? name : '$name: ${labelOf(selected)}'),
      avatar: selected == null ? const Icon(AppIcons.filterList) : null,
      selected: selected != null,
      showCheckmark: false,
      onPressed: () => _choose(context),
      onDeleted: selected == null ? null : () => onChanged(null),
      deleteButtonTooltipMessage: '$name filtresini kaldır',
    );
  }
}
