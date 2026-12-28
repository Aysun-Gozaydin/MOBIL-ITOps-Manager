import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/user_rules.dart';
import '../../../models/enums.dart';
import '../../../providers/user_list_provider.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/filter_menu.dart';

/// Arama ve süzgeçler (FR-48).
class UserFilterBar extends StatelessWidget {
  const UserFilterBar({super.key, required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<UserListProvider>();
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
          AppSearchBar.field(
            controller: searchController,
            onChanged: list.setQuery,
            hint: 'Kullanıcı ara…',
            helper: 'Ad, e-posta veya unvan',
          ),
          Wrap(
            spacing: AppSizes.sm,
            children: [
              FilterMenu(
                name: 'Durum',
                value: filters.state,
                options: AccountState.values,
                labelOf: (state) => state.label,
                onChanged: list.setState,
              ),
              FilterMenu(
                name: 'Rol',
                value: filters.role,
                options: UserRole.values,
                labelOf: (role) => role.label,
                onChanged: list.setRole,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
