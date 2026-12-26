import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_icons.dart';
import '../../../core/permissions.dart';
import '../../../models/enums.dart';
import '../../../models/ticket.dart';
import '../../../models/user.dart';
import '../../../providers/ticket_detail_provider.dart';
import '../../../repositories/ticket_repository.dart';
import '../../../widgets/action_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/form_widgets.dart';
import 'ticket_assign_sheet.dart';
import 'ticket_errors.dart';
import 'ticket_note_sheet.dart';

/// Talebin yönetim işlemleri (FR-34, FR-35, FR-36). Yalnızca yetkili rolde gösterilir.
/// Hangi durumda ne yapılabileceği docs/modules/tickets.md "İşlem çubuğu" tablosundadır.
enum _Action {
  start('İşleme al', AppIcons.autorenew),
  resume('Devam et', AppIcons.autorenew),
  hold('Beklemeye al', AppIcons.hourglassTop),
  resolve('Çöz', AppIcons.checkCircle),
  assign('Ata', AppIcons.personAdd),
  reassign('Atananı değiştir', AppIcons.personAdd),
  unassign('Atamayı kaldır', AppIcons.close),
  priority('Önceliği değiştir', AppIcons.priorityHigh),
  category('Kategoriyi değiştir', AppIcons.category),
  type('Türü değiştir', AppIcons.confirmationNumber),
  close('Kapat', AppIcons.lock);

  const _Action(this.label, this.icon);

  final String label;
  final IconData icon;
}

class TicketActionBar extends StatelessWidget {
  const TicketActionBar({super.key, required this.detail, required this.user});

  final TicketDetail detail;
  final User user;

  TicketItem get _ticket => detail.ticket;
  bool get _isAssigned => _ticket.assigneeId != null;

  /// ADMIN atanmamış talebi işleme alamaz, önce birini atar (iş kuralı 4).
  _Action? get _primary => switch (_ticket.status) {
    TicketStatus.open when _isAssigned || canBeAssignedTickets(user.role) =>
      _Action.start,
    TicketStatus.open => _Action.assign,
    TicketStatus.inProgress => _Action.resolve,
    TicketStatus.waiting => _Action.resume,
    TicketStatus.resolved => _Action.close,
    TicketStatus.closed => null,
  };

  List<_Action> get _others {
    final next = nextTicketStatuses(user.role, _ticket.status);
    return [
      if (next.contains(TicketStatus.waiting)) _Action.hold,
      if (_ticket.status != TicketStatus.resolved) ...[
        _isAssigned ? _Action.reassign : _Action.assign,
        // İşlemde ve beklemede atanan zorunludur (iş kuralı 7).
        if (_isAssigned && _ticket.status == TicketStatus.open)
          _Action.unassign,
      ],
      _Action.priority,
      _Action.category,
      _Action.type,
      if (next.contains(TicketStatus.closed)) _Action.close,
    ].where((action) => action != _primary).toList();
  }

  Future<void> _openOthers(BuildContext context) async {
    final action = await showAppSheet<_Action>(
      context: context,
      title: 'İşlemler',
      builder: (context) => Column(
        children: [
          for (final action in _others)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(action.icon),
              title: Text(action.label),
              onTap: () => Navigator.pop(context, action),
            ),
        ],
      ),
    );
    if (action != null && context.mounted) await _run(context, action);
  }

  Future<void> _run(BuildContext context, _Action action) => switch (action) {
    _Action.start || _Action.resume => _start(context),
    _Action.hold => _change(
      context,
      (repo) => repo.changeStatus(_ticket.id, TicketStatus.waiting),
    ),
    _Action.resolve => _resolve(context),
    _Action.close => _close(context),
    _Action.assign || _Action.reassign => _assign(context),
    _Action.unassign => _change(
      context,
      (repo) => repo.assign(_ticket.id, null),
    ),
    _Action.priority => _choose(
      context,
      'Öncelik',
      TicketPriority.values,
      _ticket.priority,
      (repo, value) => repo.classify(_ticket.id, priority: value),
    ),
    _Action.category => _choose(
      context,
      'Kategori',
      TicketCategory.values,
      _ticket.category,
      (repo, value) => repo.classify(_ticket.id, category: value),
    ),
    _Action.type => _choose(
      context,
      'Tür',
      TicketType.values,
      _ticket.type,
      (repo, value) => repo.classify(_ticket.id, type: value),
    ),
  };

  /// [action]'ı gönderir; sonucu [message] ile bildirir.
  Future<void> _change(
    BuildContext context,
    Future<TicketDetail> Function(TicketRepository repo) action, {
    String Function(TicketDetail updated)? message,
  }) async {
    final provider = context.read<TicketDetailProvider>();
    final error = await provider.change(action);
    if (!context.mounted) return;
    if (error != null) return showTicketError(context, error);
    showSuccessMessage(
      context,
      message?.call(provider.detail!) ?? 'Kaydedildi',
    );
  }

  Future<void> _start(BuildContext context) => _change(
    context,
    (repo) => repo.changeStatus(_ticket.id, TicketStatus.inProgress),
    message: (updated) {
      final assignee = updated.ticket;
      // Backend başkasının işleme aldığı talepte hata vermez, güncel kaydı döner (iş kuralı 5).
      final takenByOther =
          !_isAssigned && assignee.assigneeId != user.employeeId;
      return takenByOther
          ? 'Bu talep ${assignee.assigneeName} tarafından işleme alınmış'
          : 'Kaydedildi';
    },
  );

  Future<void> _choose<T extends LabeledEnum>(
    BuildContext context,
    String title,
    List<T> options,
    T current,
    Future<TicketDetail> Function(TicketRepository repo, T value) save,
  ) async {
    final chosen = await showOptionSheet<T>(
      context: context,
      title: title,
      options: options,
      current: current,
      labelOf: (option) => option.label,
    );
    if (chosen == null || chosen == current || !context.mounted) return;
    await _change(context, (repo) => save(repo, chosen));
  }

  Future<void> _assign(BuildContext context) async {
    final provider = context.read<TicketDetailProvider>();
    final repository = context.read<TicketRepository>();
    final result = await showTicketAssignSheet(
      context,
      currentId: _ticket.assigneeId,
      loadStaff: repository.fetchWorkload,
      assign: (employeeId) =>
          provider.change((repo) => repo.assign(_ticket.id, employeeId)),
    );
    if (context.mounted) await _report(context, result);
  }

  Future<void> _resolve(BuildContext context) => _changeWithNote(
    context,
    TicketStatus.resolved,
    const TicketNoteTexts(
      title: 'Talebi çöz',
      warning: 'Çözülen talep yeniden işleme alınamaz, yalnızca kapatılabilir.',
      label: 'Çözüm açıklaması',
      emptyError: 'Çözüm açıklaması zorunludur',
      button: 'Talebi çöz',
    ),
    maxTicketNote,
  );

  Future<void> _close(BuildContext context) => _changeWithNote(
    context,
    TicketStatus.closed,
    const TicketNoteTexts(
      title: 'Talebi kapat',
      warning: 'Kapatılan talep yeniden açılamaz, yorum da yazılamaz.',
      label: 'Kapanış açıklaması',
      emptyError: 'Kapanış açıklaması zorunludur',
      button: 'Talebi kapat',
      isDestructive: true,
    ),
    closingNoteLimit(detail.resolutionNote),
  );

  Future<void> _changeWithNote(
    BuildContext context,
    TicketStatus status,
    TicketNoteTexts texts,
    int maxLength,
  ) async {
    final provider = context.read<TicketDetailProvider>();
    final result = await showTicketNoteSheet(
      context,
      texts: texts,
      maxLength: maxLength,
      submit: (note) => provider.change(
        (repo) => repo.changeStatus(_ticket.id, status, note: note),
      ),
    );
    if (context.mounted) await _report(context, result);
  }

  /// Panelin sonucu: null vazgeçildi, hata varsa panel bu yüzden kapandı.
  Future<void> _report(BuildContext context, SheetResult? result) async {
    if (result == null) return;
    final AppException? error = result.error;
    if (error != null) return showTicketError(context, error);
    showSuccessMessage(context, 'Kaydedildi');
  }

  @override
  Widget build(BuildContext context) {
    final primary = _primary;
    if (primary == null) {
      return ActionBar(
        primary: Text(
          'Kapalı talep değiştirilemez',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final isBusy = context.select<TicketDetailProvider, bool>(
      (provider) => provider.isChanging,
    );
    return ActionBar(
      secondary: OutlinedButton(
        onPressed: isBusy ? null : () => _openOthers(context),
        child: const Text('İşlemler'),
      ),
      primary: FilledButton.icon(
        onPressed: isBusy ? null : () => _run(context, primary),
        icon: Icon(primary.icon),
        label: Text(primary.label),
      ),
    );
  }
}
