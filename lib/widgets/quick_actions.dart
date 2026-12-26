import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import 'pressable.dart';

class QuickAction {
  const QuickAction({
    required this.icon,
    required this.label,
    required this.module,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final AppModule module;
  final VoidCallback onTap;
}

/// Yatay kaydırılan yuvarlak düğmeler (FR-74). Yetki süzmesini çağıran yapar.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.actions});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.sm,
      children: [
        for (final action in actions)
          MergeSemantics(
            child: Semantics(
              button: true,
              child: Pressable(
                onTap: action.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.sm),
                  child: Column(
                    spacing: AppSizes.sm,
                    children: [
                      Container(
                        width: AppSizes.quickAction,
                        height: AppSizes.quickAction,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.moduleColors(action.module).container,
                        ),
                        child: Icon(
                          action.icon,
                          color: context
                              .moduleColors(action.module)
                              .onContainer,
                        ),
                      ),
                      Text(
                        action.label,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
