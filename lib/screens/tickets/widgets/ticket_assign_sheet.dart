import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/ticket.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/skeleton.dart';
import '../../../widgets/status_chip.dart';
import 'ticket_note_sheet.dart';

/// Atanabilecek BT personeli, iş yüküyle; en az yüklü üstte (FR-35). Vazgeçilirse null döner.
Future<SheetResult?> showTicketAssignSheet(
  BuildContext context, {
  required int? currentId,
  required Future<List<StaffWorkload>> Function() loadStaff,
  required Future<AppException?> Function(int employeeId) assign,
}) => showAppSheet<SheetResult>(
  context: context,
  title: 'Talebi ata',
  builder: (_) =>
      _StaffList(currentId: currentId, loadStaff: loadStaff, assign: assign),
);

class _StaffList extends StatefulWidget {
  const _StaffList({
    required this.currentId,
    required this.loadStaff,
    required this.assign,
  });

  final int? currentId;
  final Future<List<StaffWorkload>> Function() loadStaff;
  final Future<AppException?> Function(int employeeId) assign;

  @override
  State<_StaffList> createState() => _StaffListState();
}

class _StaffListState extends State<_StaffList> {
  List<StaffWorkload>? _staff;
  String? _error;
  bool _isAssigning = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? keepError}) async {
    setState(() {
      _staff = null;
      _error = keepError;
    });
    try {
      final staff = await widget.loadStaff();
      if (mounted) setState(() => _staff = staff);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _assign(StaffWorkload staff) async {
    if (staff.employeeId == widget.currentId) {
      Navigator.pop(context);
      return;
    }
    AppHaptics.selection();
    setState(() {
      _isAssigning = true;
      _error = null;
    });
    final error = await widget.assign(staff.employeeId);
    if (!mounted) return;
    setState(() => _isAssigning = false);
    switch (error?.type) {
      // Kişi bu sırada pasife alınmış veya rolü değişmiştir; backend metni ham rol adı içerir.
      case AppErrorType.validation:
        await _load(
          keepError: 'Bu kişiye artık atama yapılamıyor. Liste yenilendi.',
        );
      case AppErrorType.network:
        setState(() => _error = error!.message);
      default:
        Navigator.pop(context, SheetResult(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = _staff;
    return PopScope(
      canPop: !_isAssigning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.sm,
        children: [
          if (_error != null) MessageBox(message: _error!, isError: true),
          if (staff == null && _error == null)
            const AppSkeleton(
              child: Column(
                spacing: AppSizes.lg,
                children: [
                  SkeletonBox(height: AppSizes.xxxl),
                  SkeletonBox(height: AppSizes.xxxl),
                  SkeletonBox(height: AppSizes.xxxl),
                ],
              ),
            )
          else if (staff == null)
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(AppIcons.refresh),
              label: const Text('Tekrar dene'),
            )
          else if (staff.isEmpty)
            const Text('Atanabilecek BT personeli yok')
          else
            for (final (index, person) in staff.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: !_isAssigning,
                selected: person.employeeId == widget.currentId,
                leading: ExcludeSemantics(
                  child: InitialsAvatar(
                    name: person.name,
                    module: AppModule.tickets,
                  ),
                ),
                title: Text(person.name),
                subtitle: Text(
                  '${person.activeTickets} işlemdeki talep'
                  '${person.urgentTickets > 0 ? ' · ${person.urgentTickets} acil' : ''}',
                ),
                trailing: person.employeeId == widget.currentId
                    ? const Icon(AppIcons.check, semanticLabel: 'Şu an atanan')
                    : index == 0
                    ? const StatusChip(
                        label: 'En uygun',
                        tone: StatusTone.positive,
                      )
                    : null,
                onTap: () => _assign(person),
              ),
        ],
      ),
    );
  }
}
