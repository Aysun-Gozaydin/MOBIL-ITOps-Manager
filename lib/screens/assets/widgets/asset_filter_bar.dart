import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/enums.dart';
import '../../../providers/asset_list_provider.dart';
import '../../../widgets/app_sheet.dart';

/// Arama kutusu ile durum ve kategori filtresi (FR-15).
class AssetFilterBar extends StatelessWidget {
  const AssetFilterBar({
    super.key,
    required this.searchController,
    required this.searchFocus,
  });

  final TextEditingController searchController;
  final FocusNode searchFocus;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssetListProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSizes.sm,
        AppSizes.screenPadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          ListenableBuilder(
            listenable: searchController,
            builder: (context, _) => TextField(
              controller: searchController,
              focusNode: searchFocus,
              onChanged: list.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cihaz ara',
                helperText: 'Etiket, marka, model, seri no veya sahibi',
                prefixIcon: const Icon(AppIcons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Aramayı temizle',
                        icon: const Icon(AppIcons.close),
                        onPressed: () {
                          searchController.clear();
                          list.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                name: 'Durum',
                value: list.statusFilter,
                options: AssetStatus.values,
                labelOf: (status) => status.label,
                onChanged: list.setStatusFilter,
              ),
              if (list.categories.isNotEmpty)
                FilterMenu(
                  name: 'Kategori',
                  value: list.categoryFilter,
                  options: list.categories,
                  labelOf: (category) => category.name,
                  onChanged: list.setCategoryFilter,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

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
