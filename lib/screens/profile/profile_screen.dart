import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../core/view_status.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../repositories/employee_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/card_action.dart';
import '../../widgets/centered_content.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/info_row.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/section_card.dart';
import '../../widgets/skeleton.dart';
import 'widgets/phone_sheet.dart';

/// Ekran 20: Profil (FR-53, FR-05). Kişi bilgisi oturumdan gelir; telefon dışındakileri yönetici
/// değiştirir.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => ProfileProvider(
        auth: context.read<AuthProvider>(),
        employees: context.read<EmployeeRepository>(),
        employeeId: user.employeeId,
      )..loadDepartment(),
      child: _ProfileView(user: user),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView({required this.user});

  final User user;

  Future<void> _refresh(BuildContext context) async {
    final error = await context.read<ProfileProvider>().refresh();
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  Future<void> _editPhone(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final updated = await showPhoneSheet(
      context,
      phone: user.phone,
      save: auth.updatePhone,
    );
    if (updated == null) return;
    // Panel kapandı; oturum ancak şimdi değişir (iş kuralı 5).
    auth.applyUser(updated);
    if (!context.mounted) return;
    showSuccessMessage(
      context,
      updated.phone == null ? 'Telefon silindi' : 'Telefon güncellendi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobTitle = user.jobTitle;
    final lastLoginAt = user.lastLoginAt;
    return Scaffold(
      appBar: AppBar(title: Text(AppSection.profile.label(user.role))),
      body: AppRefresh(
        onRefresh: () => _refresh(context),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: SafeArea(
            top: false,
            child: CenteredContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.lg,
                children: [
                  GradientHeader(
                    title: user.fullName,
                    subtitle: [?jobTitle, user.role.label].join(' · '),
                    // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
                    leading: ExcludeSemantics(
                      child: InitialsAvatar(
                        name: user.fullName,
                        onGradient: true,
                      ),
                    ),
                  ),
                  SectionCard(
                    title: 'İletişim',
                    footer: can(user.role, AppAction.profileUpdate)
                        ? CardAction(
                            label: user.phone == null
                                ? 'Telefon ekle'
                                : 'Telefonu güncelle',
                            icon: AppIcons.edit,
                            onPressed: () => _editPhone(context),
                          )
                        : null,
                    children: [
                      InfoRow(label: 'E-posta', value: user.email),
                      InfoRow(
                        label: 'Telefon',
                        value: user.phone ?? 'Eklenmemiş',
                      ),
                    ],
                  ),
                  SectionCard(
                    title: 'Kurum',
                    children: [
                      const _DepartmentRow(),
                      if (jobTitle != null)
                        InfoRow(label: 'Unvan', value: jobTitle),
                      Text(
                        'Bu bilgileri yöneticiniz günceller.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  SectionCard(
                    title: 'Hesap',
                    footer: CardAction(
                      label: 'Parolamı değiştir',
                      icon: AppIcons.lock,
                      onPressed: () => context.push(AppRoutes.changePassword),
                    ),
                    children: [
                      if (lastLoginAt != null)
                        InfoRow(
                          label: 'Son giriş',
                          value: formatDateTime(lastLoginAt),
                        ),
                      InfoRow(
                        label: 'Hesap açılışı',
                        value: formatDate(user.createdAt),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Birim ayrı bir uçtan gelir; kendi yükleniyor ve hata görünümü vardır.
class _DepartmentRow extends StatelessWidget {
  const _DepartmentRow();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    return switch (profile.departmentStatus) {
      ViewStatus.data || ViewStatus.empty => InfoRow(
        label: 'Birim',
        value: profile.department ?? '',
      ),
      ViewStatus.loading => const AppSkeleton(
        child: SkeletonBox(widthFactor: 0.6),
      ),
      ViewStatus.error => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoRow(label: 'Birim', value: 'Alınamadı'),
          TextButton.icon(
            onPressed: profile.loadDepartment,
            icon: const Icon(AppIcons.refresh),
            label: const Text('Tekrar dene'),
          ),
        ],
      ),
    };
  }
}
