import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/enums.dart';

/// Zorunlu tek seçim, çiplerle: cihazın fiziksel durumu, bakım türü. Boş gelirse kullanıcı seçer.
class ChoiceField<T extends LabeledEnum> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.emptyError,
    required this.onChanged,
    this.serverError,
  });

  final String label;
  final List<T> options;
  final T? value;
  final String emptyError;
  final ValueChanged<T> onChanged;
  final String? serverError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormField<T>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) => value == null ? emptyError : null,
      builder: (field) {
        final error = field.errorText ?? serverError;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSizes.sm,
          children: [
            Text('$label *', style: theme.textTheme.titleSmall),
            Wrap(
              spacing: AppSizes.sm,
              children: [
                for (final option in options)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: option == value,
                    onSelected: (_) {
                      onChanged(option);
                      field.didChange(option);
                    },
                  ),
              ],
            ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
