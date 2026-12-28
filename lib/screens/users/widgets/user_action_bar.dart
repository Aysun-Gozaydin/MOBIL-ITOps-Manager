import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/user_rules.dart';
import '../../../models/enums.dart';
import '../../../models/user.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/user_detail_provider.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import 'user_errors.dart';

const _openWork =
    'Üzerindeki açık talepler ve bakımlar kendiliğinden devredilmez; başka '
    'birine atayın.';

/// Hesabın işlem çubuğu (FR-49, FR-50, FR-51). Hangi durumda ne yapılabileceği `user_rules.dart`
/// dosyasındadır; işlem yoksa nedeni yazar.
class UserActionBar extends StatelessWidget {
  const UserActionBar({
    super.key,
    required this.me,
    required this.user,
    required this.isEmployeeActive,
  });

  final User me;
  final User user;
  final bool isEmployeeActive;

  static String _label(UserOperation operation) => switch (operation) {
    UserOperation.approve => 'Onayla',
    UserOperation.reject => 'Reddet',
    UserOperation.changeRole => 'Rolü değiştir',
    UserOperation.disable => 'Hesabı kapat',
    UserOperation.enable => 'Hesabı aç',
  };

  static IconData _icon(UserOperation operation) => switch (operation) {
    UserOperation.approve || UserOperation.enable => AppIcons.checkCircle,
    UserOperation.changeRole => AppIcons.verifiedUser,
    UserOperation.reject || UserOperation.disable => AppIcons.doNotDisturbOn,
  };

  Future<void> _run(BuildContext context, UserOperation operation) async {
    final provider = context.read<UserDetailProvider>();
    if (operation == UserOperation.changeRole) return _changeRole(context);
    final (title, message, status, done) = switch (operation) {
      UserOperation.approve => (
        'Başvuru onaylansın mı?',
        '${user.fullName}, ${user.email} adresiyle ${user.role.label} olarak '
            'giriş yapabilecek. Hesap yeniden "Onay bekliyor" durumuna dönmez.',
        AccountStatus.active,
        'Başvuru onaylandı',
      ),
      UserOperation.reject => (
        'Başvuru reddedilsin mi?',
        '${user.fullName} giriş yapamaz ve yeniden başvuramaz. Hesabı sonra '
            'buradan açabilirsiniz.',
        AccountStatus.disabled,
        'Başvuru reddedildi',
      ),
      UserOperation.disable => (
        'Hesap kapatılsın mı?',
        [
          '${user.fullName} hemen çıkarılır ve giriş yapamaz. Zimmetindeki '
              'cihazlar üzerinde kalır.',
          if (user.role == UserRole.itStaff) _openWork,
        ].join('\n\n'),
        AccountStatus.disabled,
        'Hesap kapatıldı',
      ),
      _ => (
        'Hesap açılsın mı?',
        AccountState.of(user) == AccountState.rejected
            ? '${user.fullName} giriş yapabilecek.'
            : '${user.fullName} yeniden giriş yapabilecek.',
        AccountStatus.active,
        'Hesap açıldı',
      ),
    };
    final confirmed = await showConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: _label(operation),
      isDestructive: status == AccountStatus.disabled,
    );
    if (!confirmed || !context.mounted) return;
    await _send(context, () => provider.changeStatus(status), done);
  }

  Future<void> _changeRole(BuildContext context) async {
    final provider = context.read<UserDetailProvider>();
    final role = await showOptionSheet<UserRole>(
      context: context,
      title: 'Rol seçin',
      options: UserRole.values,
      current: user.role,
      labelOf: (role) => role.label,
      detailOf: roleSummary,
    );
    if (role == null || role == user.role || !context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Rol değiştirilsin mi?',
      message: [
        '${user.fullName}, ${user.role.label} yerine ${role.label} olsun mu? '
            'Yeni yetkiler hemen geçerli olur.',
        if (role == UserRole.admin)
          'Yönetici bütün hesapları ve kayıtları değiştirebilir.',
        if (user.role == UserRole.itStaff) _openWork,
      ].join('\n\n'),
      confirmLabel: 'Değiştir',
    );
    if (!confirmed || !context.mounted) return;
    await _send(context, () => provider.changeRole(role), 'Rol değiştirildi');
  }

  Future<void> _send(
    BuildContext context,
    Future<AppException?> Function() request,
    String done,
  ) async {
    final provider = context.read<UserDetailProvider>();
    final auth = context.read<AuthProvider>();
    final error = await request();
    if (!context.mounted) return;
    if (error == null) return showSuccessMessage(context, done);
    if (error.type == AppErrorType.sessionExpired) return;
    if (error.type == AppErrorType.conflict) {
      await showConflictDialog(context, userConflictMessage(error));
    } else {
      showMessage(context, error.message);
    }
    if (error.type == AppErrorType.forbidden) {
      // Kendi rolü bu sırada düşürülmüş: oturum yenilenince menü ve rota da değişir.
      try {
        await auth.refreshUser();
      } on AppException {
        // Sonraki istek aynı cevabı alır.
      }
      return;
    }
    // Kayıt bu sırada değişmiş ya da istek sunucuya ulaşmış olabilir.
    await provider.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final operations = userOperations(
      actor: me,
      target: user,
      isEmployeeActive: isEmployeeActive,
    );
    if (operations.isEmpty) {
      return ActionBar(
        primary: Text(
          userLockReason(
                actor: me,
                target: user,
                isEmployeeActive: isEmployeeActive,
              ) ??
              '',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final isBusy = context.select<UserDetailProvider, bool>(
      (provider) => provider.isChanging,
    );
    VoidCallback? run(UserOperation operation) =>
        isBusy ? null : () => _run(context, operation);
    final primary = operations.first;
    return ActionBar(
      secondary: operations.length < 2
          ? null
          : OutlinedButton(
              onPressed: run(operations[1]),
              // "Hesabı kapat" 360 dp genişlikte tek satıra sığsın.
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
              ),
              child: Text(_label(operations[1])),
            ),
      primary: FilledButton.icon(
        onPressed: run(primary),
        icon: Icon(_icon(primary)),
        label: Text(_label(primary)),
      ),
    );
  }
}
