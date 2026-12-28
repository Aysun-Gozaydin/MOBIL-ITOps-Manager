import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/user_rules.dart';
import '../../../models/employee.dart';
import '../../../models/user.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/info_row.dart';
import '../../../widgets/section_card.dart';

/// Kullanıcı detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class UserSections extends StatelessWidget {
  const UserSections({super.key, required this.user, required this.employee});

  final User user;

  /// Alınamadıysa null.
  final EmployeeOption? employee;

  @override
  Widget build(BuildContext context) {
    final account = SectionCard(
      title: 'Hesap',
      icon: AppIcons.verifiedUser,
      module: AppModule.management,
      children: [
        InfoRow(label: 'Rol', value: user.role.label),
        InfoRow(label: 'Durum', value: AccountState.of(user).label),
        InfoRow(label: 'Kayıt', value: formatDate(user.createdAt)),
        if (user.approvedAt case final date?)
          InfoRow(label: 'Onay', value: formatDate(date)),
        InfoRow(
          label: 'Son giriş',
          value: switch (user.lastLoginAt) {
            final time? => formatDateTime(time),
            null => 'Henüz giriş yapmadı',
          },
        ),
        if (user.mustChangePassword)
          const MessageBox(message: 'Geçici parolasını henüz değiştirmedi'),
      ],
    );
    final person = SectionCard(
      title: 'Kişi',
      icon: AppIcons.person,
      module: AppModule.management,
      children: [
        InfoRow(label: 'E-posta', value: user.email),
        InfoRow(label: 'Telefon', value: user.phone ?? 'Eklenmemiş'),
        InfoRow(label: 'Birim', value: employee?.departmentName ?? 'Alınamadı'),
        if (employee?.isActive == false)
          const MessageBox(message: 'Çalışan kaydı pasif'),
      ],
    );
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.lg,
        children: [account, person],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(child: account),
        Expanded(child: person),
      ],
    );
  }
}
