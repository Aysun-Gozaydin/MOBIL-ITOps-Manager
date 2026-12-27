import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/assignment.dart';
import '../../models/user.dart';
import '../../providers/assignment_detail_provider.dart';
import '../../providers/assignment_history_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_chip.dart';
import 'widgets/assignment_action_bar.dart';
import 'widgets/assignment_sections.dart';

/// Ekran 9: Zimmet detayı, işlemleri ve cihazın zimmet geçmişi (FR-23, FR-25 - FR-27).
class AssignmentDetailScreen extends StatelessWidget {
  const AssignmentDetailScreen({
    super.key,
    required this.assignmentId,
    this.state,
  });

  final int assignmentId;

  /// Listeden gelen durum: ikon kutusu detay yüklenmeden yerine uçar.
  final AssignmentState? state;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((a) => a.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => AssignmentDetailProvider(
        repository: context.read<AssignmentRepository>(),
        assignmentId: assignmentId,
      )..load(),
      child: _AssignmentDetailView(user: user, state: state),
    );
  }
}

class _AssignmentDetailView extends StatelessWidget {
  const _AssignmentDetailView({required this.user, required this.state});

  final User user;
  final AssignmentState? state;

  Future<void> _refresh(BuildContext context) async {
    if (can(user.role, AppAction.assignmentListAll)) {
      context.read<AssignmentHistoryProvider>().refresh();
    }
    final error = await context.read<AssignmentDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  void _goBack(BuildContext context) => context.canPop()
      ? context.pop()
      : context.go(AppSection.assignments.route);

  Widget _badge(int id, AssignmentState? shown) => ModuleBadge(
    module: AppModule.assignments,
    icon: shown == null
        ? AppIcons.assignmentInd
        : StatusChip.assignmentIconOf(shown),
    heroId: id,
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AssignmentDetailProvider>();
    final assignment = provider.assignment;
    final error = provider.error;
    final isUnreachable =
        error?.type == AppErrorType.notFound ||
        error?.type == AppErrorType.forbidden;
    return Scaffold(
      appBar: AppBar(title: Text('Zimmet #${provider.assignmentId}')),
      bottomNavigationBar:
          assignment != null && AssignmentActionBar.isShownFor(user, assignment)
          ? AssignmentActionBar(assignment: assignment, user: user)
          : null,
      body: isUnreachable
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: error!.message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => _goBack(context),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: provider.status,
              error: error,
              onRetry: provider.load,
              loading: SkeletonDetail(
                badge: _badge(provider.assignmentId, state),
              ),
              // Geçmiş cihaza bağlıdır; hangi cihaz olduğu detay gelince belli olur. Yalnızca bölümü
              // gösterilen rolde oluşur, EMPLOYEE'de istek hiç gitmez.
              builder: (context) => ChangeNotifierProvider(
                create: (context) => AssignmentHistoryProvider(
                  repository: context.read<AssignmentRepository>(),
                  assetId: assignment!.assetId,
                )..load(),
                child: Builder(
                  builder: (context) => _content(context, assignment!),
                ),
              ),
            ),
    );
  }

  Widget _content(BuildContext context, Assignment assignment) => AppRefresh(
    module: AppModule.assignments,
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
              module: AppModule.assignments,
              leading: _badge(assignment.id, assignment.state),
              title: assignment.assetName,
              subtitle: '${assignment.assetTag} · ${assignment.categoryName}',
              footer: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusChip.assignment(assignment.state),
              ),
            ),
            AssignmentSections(assignment: assignment, role: user.role),
          ],
        ),
      ),
    ),
  );
}
