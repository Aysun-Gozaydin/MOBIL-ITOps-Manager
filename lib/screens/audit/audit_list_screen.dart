import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_icons.dart';
import '../../core/audit_text.dart';
import '../../core/formatters.dart';
import '../../models/audit_entry.dart';
import '../../providers/audit_list_provider.dart';
import '../../repositories/audit_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/app_list_row.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/paged_list_view.dart';
import '../home/home_content.dart';
import 'widgets/audit_detail_sheet.dart';
import 'widgets/audit_filter_bar.dart';

/// Backend'in günlüğe yazmadığı işlemler; ekran kaydın eksiksiz olduğunu iddia etmez.
const _missingNote =
    'Departman, çalışan ve parola değişiklikleri burada görünmez.';

/// Ekran 27: Denetim kaydı (FR-60, FR-61). Salt okunurdur.
class AuditListScreen extends StatelessWidget {
  const AuditListScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        AuditListProvider(context.read<AuditRepository>())..load(),
    child: const _AuditListView(),
  );
}

class _AuditListView extends StatefulWidget {
  const _AuditListView();

  @override
  State<_AuditListView> createState() => _AuditListViewState();
}

class _AuditListViewState extends State<_AuditListView> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(AuditFilters filters) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<AuditListProvider>().applyFilters(filters);
  }

  void _clearFilters() {
    final previous = context.read<AuditListProvider>().filters;
    _show(AuditListProvider.noFilters);
    showUndoMessage(
      context,
      'Filtreler temizlendi',
      onUndo: () {
        // Kullanıcı bu sırada listeden çıkmış olabilir.
        if (mounted) _show(previous);
      },
    );
  }

  /// Bölüm başlığı günü söylemiyorsa tarih de yazılır.
  static String _timeText(DateTime time, DateGroup group) => switch (group) {
    DateGroup.today || DateGroup.yesterday => formatTime(time),
    DateGroup.thisWeek || DateGroup.older => formatDateTime(time),
  };

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AuditListProvider>();
    final now = context.read<Clock>()();
    DateGroup groupOf(AuditEntry entry) => DateGroup.of(entry.createdAt, now);
    return Scaffold(
      appBar: AppBar(title: const Text('Denetim kaydı')),
      body: PagedListView(
        list: list,
        module: AppModule.management,
        scrollController: _scroll,
        filterBar: AuditFilterBar(onChanged: _show),
        totalText: '${list.total} kayıt\n$_missingNote',
        sectionOf: (entry) => groupOf(entry).label,
        empty: list.isFiltered
            ? EmptyListInfo(
                icon: AppIcons.history,
                illustration: IllustrationKind.noResults,
                message: 'Bu ölçütlere uyan kayıt yok',
                hint: _missingNote,
                action: FilledButton.tonal(
                  onPressed: _clearFilters,
                  child: const Text('Filtreleri temizle'),
                ),
              )
            : const EmptyListInfo(
                icon: AppIcons.history,
                message: 'Henüz kayıt yok',
                hint: _missingNote,
              ),
        itemBuilder: (entry) => AppListRow(
          key: ValueKey(entry.id),
          leading: ModuleBadge(
            module: AppModule.management,
            icon: auditIconOf(entry.action),
          ),
          title: '${auditActionLabel(entry)} · ${auditRecordLabel(entry)}',
          details:
              '${auditActorLabel(entry)} · '
              '${_timeText(entry.createdAt, groupOf(entry))}',
          onTap: () => showAuditDetail(context, entry),
        ),
      ),
    );
  }
}

IconData auditIconOf(AuditAction? action) => switch (action) {
  AuditAction.create => AppIcons.addCircle,
  AuditAction.update => AppIcons.edit,
  AuditAction.statusChange => AppIcons.autorenew,
  AuditAction.assign => AppIcons.assignmentInd,
  AuditAction.returned => AppIcons.assignmentReturn,
  AuditAction.delete => AppIcons.delete,
  AuditAction.loginSuccess => AppIcons.person,
  AuditAction.loginFailed => AppIcons.error,
  AuditAction.roleChange => AppIcons.verifiedUser,
  AuditAction.passwordReset => AppIcons.lock,
  AuditAction.deactivate => AppIcons.doNotDisturbOn,
  null => AppIcons.history,
};
