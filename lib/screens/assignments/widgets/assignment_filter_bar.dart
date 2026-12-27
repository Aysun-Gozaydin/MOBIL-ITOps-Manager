import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../models/assignment_filters.dart';
import '../../../providers/assignment_list_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/filter_menu.dart';

/// Arama ve filtreler (FR-22). Kendi zimmetlerini gören rolde yalnızca durum filtresi vardır.
class AssignmentFilterBar extends StatelessWidget {
  const AssignmentFilterBar({super.key, required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AssignmentListProvider>();
    final filters = list.filters;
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
          if (list.showsAll)
            AppSearchBar.field(
              controller: searchController,
              onChanged: list.setQuery,
              hint: 'Zimmet ara…',
              helper: 'Etiket, marka, model veya çalışan adı',
            ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                name: 'Durum',
                value: filters.state,
                options: AssignmentFilters.optionsFor(list.showsAll),
                labelOf: (state) => state.label,
                onChanged: list.setState,
              ),
              if (list.showsAll)
                FilterMenu(
                  name: 'Kişi',
                  value: filters.mine ? true : null,
                  options: const [true],
                  labelOf: (_) => 'Bana zimmetli',
                  onChanged: (mine) => list.setMine(mine ?? false),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
