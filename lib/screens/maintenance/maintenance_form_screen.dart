import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/maintenance_rules.dart';
import '../../core/permissions.dart';
import '../../core/view_status.dart';
import '../../models/enums.dart';
import '../../models/maintenance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/maintenance_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/skeleton.dart';
import 'widgets/maintenance_action_bar.dart';
import 'widgets/maintenance_form.dart';

/// Ekran 15: Bakım formu. Planlama ve düzenleme aynı ekrandır (FR-38, FR-40).
class MaintenanceFormScreen extends StatelessWidget {
  /// [assetId] verilirse o cihaz seçili açılır; [ticketId] o cihazın talebidir.
  const MaintenanceFormScreen.plan({super.key, this.assetId, this.ticketId})
    : maintenanceId = null;

  const MaintenanceFormScreen.edit({super.key, required int this.maintenanceId})
    : assetId = null,
      ticketId = null;

  final int? maintenanceId;
  final int? assetId;
  final int? ticketId;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    final id = maintenanceId;
    return ChangeNotifierProvider(
      create: (_) => FormSubmitProvider(),
      child: id == null
          ? MaintenanceForm(role: role, assetId: assetId, ticketId: ticketId)
          : _RecordLoader(maintenanceId: id, role: role),
    );
  }
}

/// Düzenlemeden önce kaydı yeniden okur: backend gönderilmeyen alanı sildiği için form eski
/// bilgiyle açılmamalıdır (iş kuralı 6).
class _RecordLoader extends StatefulWidget {
  const _RecordLoader({required this.maintenanceId, required this.role});

  final int maintenanceId;
  final UserRole role;

  @override
  State<_RecordLoader> createState() => _RecordLoaderState();
}

class _RecordLoaderState extends State<_RecordLoader> {
  ViewStatus _status = ViewStatus.loading;
  MaintenanceItem? _item;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = ViewStatus.loading);
    try {
      final detail = await context.read<MaintenanceRepository>().fetchDetail(
        widget.maintenanceId,
      );
      if (!mounted) return;
      setState(() {
        _item = detail.item;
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

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item != null && canUpdateMaintenance(widget.role, item.status)) {
      return MaintenanceForm(role: widget.role, item: item);
    }
    final isUnreachable =
        _error?.type == AppErrorType.notFound ||
        _error?.type == AppErrorType.forbidden;
    final message = item != null
        ? maintenanceClosedMessage
        : isUnreachable
        ? _error!.message
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text(MaintenanceForm.editTitle)),
      body: message != null && _status != ViewStatus.loading
          ? StatusMessage(
              icon: AppIcons.searchOff,
              message: message,
              isError: true,
              action: FilledButton.tonal(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppSection.maintenance.route),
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
