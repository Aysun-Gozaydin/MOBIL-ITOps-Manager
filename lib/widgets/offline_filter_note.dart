import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// İnternet yokken süzgeçlerin altındaki açıklama (FR-63). Saklanan satırlarda aranmaz: kopya listenin
/// tamamı değildir ve aranan her alanı içermez.
class OfflineFilterNote extends StatelessWidget {
  const OfflineFilterNote({super.key, this.hasSearch = true, this.onReset});

  final bool hasSearch;

  /// Listeyi saklanan ilk haline döndürür; liste zaten o haldeyse null.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasSearch
              ? 'Arama ve filtreler internet gelince açılır.'
              : 'Filtreler internet gelince açılır.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (onReset != null)
          TextButton(
            onPressed: onReset,
            // Yazı, üstündeki satırla aynı hizada başlar.
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(right: AppSizes.sm),
            ),
            child: Text(
              hasSearch ? 'Arama ve filtreyi sıfırla' : 'Filtreyi sıfırla',
            ),
          ),
      ],
    );
  }
}
