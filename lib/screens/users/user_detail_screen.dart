import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../core/user_rules.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_detail_provider.dart';
import '../../repositories/employee_repository.dart';
import '../../repositories/user_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_chip.dart';
import 'widgets/user_action_bar.dart';
import 'widgets/user_sections.dart';

/// Ekran 19: Kullanıcı detayı, başvuru onayı, rol ve hesap durumu (FR-48 - FR-51).
class UserDetailScreen extends StatelessWidget {
  const UserDetailScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context) {
    final me = context.select<AuthProvider, User?>((a) => a.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (me == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => UserDetailProvider(
        users: context.read<UserRepository>(),
        employees: context.read<EmployeeRepository>(),
        userId: userId,
      )..load(),
      child: _UserDetailView(me: me),
    );
  }
}

class _UserDetailView extends StatelessWidget {
  const _UserDetailView({required this.me});

  final User me;

  Future<void> _refresh(BuildContext context) async {
    final error = await context.read<UserDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserDetailProvider>();
    final user = provider.user;
    final error = provider.error;
    final isUnreachable =
        error?.type == AppErrorType.notFound ||
        error?.type == AppErrorType.forbidden;
    return Scaffold(
      appBar: AppBar(title: const Text('Kullanıcı')),
      // BT personeli kullanıcıları yalnızca görür.
      bottomNavigationBar:
          user != null && can(me.role, AppAction.userChangeStatus)
          ? UserActionBar(
              me: me,
              user: user,
              isEmployeeActive: provider.isEmployeeActive,
            )
          : null,
      body: isUnreachable
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: error!.message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppSection.users.route),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: provider.status,
              error: error,
              onRetry: provider.load,
              loading: const SkeletonDetail(sections: 2),
              builder: (context) => _content(context, provider, user!),
            ),
    );
  }

  Widget _content(
    BuildContext context,
    UserDetailProvider provider,
    User user,
  ) => AppRefresh(
    module: AppModule.management,
    onRefresh: () => _refresh(context),
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.lg,
          children: [
            GradientHeader(
              module: AppModule.management,
              title: user.fullName,
              subtitle: user.jobTitle,
              // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
              leading: ExcludeSemantics(
                child: InitialsAvatar(
                  name: user.fullName,
                  module: AppModule.management,
                  onGradient: true,
                ),
              ),
              footer: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusChip.account(AccountState.of(user)),
              ),
            ),
            UserSections(user: user, employee: provider.employee),
          ],
        ),
      ),
    ),
  );
}
