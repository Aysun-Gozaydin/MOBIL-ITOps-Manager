import 'package:flutter/material.dart';

import '../core/app_theme.dart';

const _constraints = BoxConstraints(maxWidth: AppSizes.maxDialogWidth);

/// Silme ve geri alınamayan işlemlerden önceki onay (NFR-08). Dışarı dokunmak "Vazgeç" sayılır.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        constraints: _constraints,
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Kayıt çakışması (409): kullanıcı okuyup kapatır (docs/03 "Hataların ele alınması").
Future<void> showConflictDialog(BuildContext context, String message) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        constraints: _constraints,
        scrollable: true,
        title: const Text('İşlem yapılamadı'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
