import 'package:flutter/material.dart';

import 'confirm_dialog.dart';

/// Kaydedilmemiş değişiklik varken geri tuşunda sorar; gönderim sürerken çıkışı engeller.
class UnsavedChangesScope extends StatelessWidget {
  const UnsavedChangesScope({
    super.key,
    required this.isDirty,
    required this.isBusy,
    required this.child,
  });

  final bool isDirty;
  final bool isBusy;
  final Widget child;

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showConfirmDialog(
      context,
      title: 'Değişiklikler kaybolacak',
      message: 'Kaydetmeden çıkarsanız girdiğiniz bilgiler silinir.',
      confirmLabel: 'Çık',
      isDestructive: true,
    );
    if (leave && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !isDirty && !isBusy,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !isBusy) _confirmLeave(context);
    },
    child: child,
  );
}
