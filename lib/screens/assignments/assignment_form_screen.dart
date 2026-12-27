import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/permissions.dart';
import '../../core/view_status.dart';
import '../../models/assignment.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/skeleton.dart';
import 'widgets/assignment_form.dart';
import 'widgets/assignment_form_mode.dart';

/// Ekran 10: Zimmet formu. Tek ekran, üç kip: zimmetle, iade al, devret (FR-24, FR-26, FR-27).
class AssignmentFormScreen extends StatelessWidget {
  /// [assetId] verilirse o cihaz seçili açılır.
  const AssignmentFormScreen.assign({super.key, this.assetId})
    : mode = AssignmentFormMode.assign,
      assignmentId = null;

  const AssignmentFormScreen.giveBack({
    super.key,
    required int this.assignmentId,
  }) : mode = AssignmentFormMode.giveBack,
       assetId = null;

  const AssignmentFormScreen.transfer({
    super.key,
    required int this.assignmentId,
  }) : mode = AssignmentFormMode.transfer,
       assetId = null;

  final AssignmentFormMode mode;
  final int? assetId;
  final int? assignmentId;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    final id = assignmentId;
    return ChangeNotifierProvider(
      create: (_) => FormSubmitProvider(),
      child: id == null
          ? AssignmentForm(mode: mode, role: role, assetId: assetId)
          : _RecordLoader(
              assignmentId: id,
              mode: mode,
              role: role,
              builder: (assignment) => AssignmentForm(
                mode: mode,
                role: role,
                assignment: assignment,
              ),
            ),
    );
  }
}

/// İade ve devirden önce zimmeti getirir. Kayıt bir kez okunur: gönderimden sonra değişen kayıt,
/// kapanmakta olan formu "zaten kapanmış" ekranına çevirmesin.
class _RecordLoader extends StatefulWidget {
  const _RecordLoader({
    required this.assignmentId,
    required this.mode,
    required this.role,
    required this.builder,
  });

  final int assignmentId;
  final AssignmentFormMode mode;
  final UserRole role;
  final Widget Function(Assignment assignment) builder;

  @override
  State<_RecordLoader> createState() => _RecordLoaderState();
}

class _RecordLoaderState extends State<_RecordLoader> {
  ViewStatus _status = ViewStatus.loading;
  Assignment? _assignment;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = ViewStatus.loading);
    try {
      final assignment = await context
          .read<AssignmentRepository>()
          .fetchAssignment(widget.assignmentId);
      if (!mounted) return;
      setState(() {
        _assignment = assignment;
        _status = ViewStatus.data;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _status = ViewStatus.error;
      });
    }
  }

  /// Form açılamıyorsa nedeni; açılabiliyorsa null.
  String? _blockedReason(Assignment assignment) {
    if (!assignment.state.isActive) return 'Bu zimmet zaten kapanmış';
    return widget.mode == AssignmentFormMode.transfer
        ? transferLockReason(assignment)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final assignment = _assignment;
    final blocked = assignment == null ? null : _blockedReason(assignment);
    if (assignment != null && blocked == null) {
      return widget.builder(assignment);
    }
    final isUnreachable =
        _error?.type == AppErrorType.notFound ||
        _error?.type == AppErrorType.forbidden;
    final message = blocked ?? (isUnreachable ? _error!.message : null);
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode.title)),
      body: message != null && _status != ViewStatus.loading
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppSection.assignments.route),
                child: const Text('Geri dön'),
              ),
            )
          : AsyncView(
              status: _status,
              error: _error,
              onRetry: _load,
              loading: const SkeletonDetail(),
              builder: (_) => const SizedBox.shrink(),
            ),
    );
  }
}
