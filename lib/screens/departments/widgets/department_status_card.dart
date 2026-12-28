import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/department.dart';
import '../../../repositories/department_repository.dart';
import '../../../repositories/employee_repository.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/section_card.dart';

/// Formun "Durum" bölümü (FR-59). Ad ve açıklamadan ayrı, hemen kaydedilir; formda yazılanlar kalır.
class DepartmentStatusCard extends StatefulWidget {
  const DepartmentStatusCard({super.key, required this.department});

  final Department department;

  @override
  State<DepartmentStatusCard> createState() => _DepartmentStatusCardState();
}

class _DepartmentStatusCardState extends State<DepartmentStatusCard> {
  late bool _isActive = widget.department.active;
  bool _isBusy = false;

  /// Alınamadıysa null: düğme açık kalır, son kararı backend verir.
  int? _employeeCount;
  bool _isCounting = true;

  @override
  void initState() {
    super.initState();
    _count();
  }

  Future<void> _count() async {
    int? count;
    try {
      final counts = await context
          .read<EmployeeRepository>()
          .countActiveByDepartment();
      count = counts[widget.department.id] ?? 0;
    } on AppException {
      // Eski sayı yanıltır.
    }
    if (!mounted) return;
    setState(() {
      _employeeCount = count;
      _isCounting = false;
    });
  }

  Future<void> _deactivate() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Departman pasife alınsın mı?',
      message:
          'Yeni cihaz ve çalışan seçimlerinde çıkmaz. Sonra yeniden '
          'açabilirsiniz.',
      confirmLabel: 'Pasife al',
      isDestructive: true,
    );
    if (confirmed && mounted) await _send(active: false);
  }

  Future<void> _send({required bool active}) async {
    setState(() => _isBusy = true);
    AppException? error;
    try {
      final saved = await context.read<DepartmentRepository>().changeStatus(
        widget.department.id,
        active: active,
      );
      _isActive = saved.active;
    } on AppException catch (e) {
      error = e;
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (error == null) {
      showSuccessMessage(
        context,
        _isActive ? 'Departman yeniden açıldı' : 'Departman pasife alındı',
      );
    } else if (error.type == AppErrorType.conflict) {
      // Bu sırada çalışan eklenmiş.
      await showConflictDialog(context, error.message);
      if (mounted) await _count();
    } else if (error.type != AppErrorType.sessionExpired) {
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _employeeCount ?? 0;
    final hasEmployees = _isActive && count > 0;
    final canPress = !_isBusy && !_isCounting && !hasEmployees;
    return SectionCard(
      title: 'Durum',
      icon: _isActive ? AppIcons.checkCircle : AppIcons.doNotDisturbOn,
      module: AppModule.management,
      spacing: AppSizes.lg,
      children: [
        Text(
          hasEmployees
              ? '$count aktif çalışanı var; pasife alınamaz'
              : _isActive
              ? 'Aktif'
              : 'Pasif: yeni cihaz ve çalışan seçimlerinde çıkmaz',
        ),
        OutlinedButton(
          onPressed: !canPress
              ? null
              : _isActive
              ? _deactivate
              : () => _send(active: true),
          child: Text(_isActive ? 'Pasife al' : 'Yeniden aç'),
        ),
      ],
    );
  }
}
