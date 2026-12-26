import 'package:flutter/material.dart';

/// Bölüm başlığı. [onSeeAll] yalnızca hedef liste yapılmışsa verilir (K26).
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      if (onSeeAll != null)
        TextButton(
          onPressed: onSeeAll,
          child: Text('Tümünü gör ›', semanticsLabel: '$title: tümünü gör'),
        ),
    ],
  );
}
