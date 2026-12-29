import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../core/notification_target.dart';
import '../../core/permissions.dart';
import '../../models/app_notification.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_badge_provider.dart';
import '../../providers/notification_list_provider.dart';
import '../../repositories/notification_repository.dart';
import '../../services/list_cache.dart';
import '../../widgets/aligned_app_bar.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/offline_filter_note.dart';
import '../../widgets/paged_list_view.dart';
import '../home/home_content.dart' show Clock;
import 'widgets/notification_tile.dart';

/// Ekran 16: Bildirimler. Her rol yalnızca kendi bildirimlerini görür (FR-41 - FR-45).
class NotificationListScreen extends StatelessWidget {
  const NotificationListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => NotificationListProvider(
        repository: context.read<NotificationRepository>(),
        badge: context.read<NotificationBadgeProvider>(),
        onDeleteFailed: (error) {
          if (!context.mounted || error.type == AppErrorType.sessionExpired) {
            return;
          }
          showMessage(context, 'Bildirim silinemedi. ${error.message}');
        },
        cache: context.read<ListCache>(),
      )..load(),
      child: _NotificationListView(role: role),
    );
  }
}

class _NotificationListView extends StatefulWidget {
  const _NotificationListView({required this.role});

  final UserRole role;

  @override
  State<_NotificationListView> createState() => _NotificationListViewState();
}

class _NotificationListViewState extends State<_NotificationListView> {
  final _scroll = ScrollController();
  late final NotificationListProvider _list;
  late final AppLifecycleListener _lifecycle;
  late final Timer _clockTick;

  /// Ekrandaki "Geri al" mesajı; başka mesaj onun yerine geçtiyse veya kapandıysa null.
  Object? _undoMessage;

  @override
  void initState() {
    super.initState();
    _list = context.read<NotificationListProvider>()
      ..addListener(_closeUndoIfSent);
    // Uygulama kapatılırsa bekleyen silme kaybolmasın (iş kuralı 10). Android kapatmadan önce
    // uygulamayı arka plana alır.
    _lifecycle = AppLifecycleListener(
      onHide: _list.commitPendingDelete,
      onDetach: _list.commitPendingDelete,
    );
    // "5 dakika önce" ekran açık kalınca eskimesin.
    _clockTick = Timer.periodic(relativeTimeStep, (_) => setState(() {}));
  }

  /// İstek gittiyse "Geri al" artık çalışmaz; mesaj da kalmaz.
  void _closeUndoIfSent() {
    if (_undoMessage == null || _list.pendingDelete != null) return;
    _undoMessage = null;
    ScaffoldMessenger.of(context).clearSnackBars();
  }

  void _delete(AppNotification notification) {
    _list.delete(notification);
    final message = _undoMessage = Object();
    showUndoMessage(
      context,
      notification.type.isReminder
          ? 'Bildirim silindi. İş tamamlanmadıysa yeniden gelebilir.'
          : 'Bildirim silindi',
      onUndo: () {
        // Kullanıcı bu sırada çıkış yapmış olabilir.
        if (mounted) _list.undoDelete();
      },
    ).then((_) {
      if (_undoMessage == message) _undoMessage = null;
    });
  }

  @override
  void dispose() {
    _clockTick.cancel();
    _lifecycle.dispose();
    _list.removeListener(_closeUndoIfSent);
    _scroll.dispose();
    super.dispose();
  }

  /// İlgili kayıt hemen açılır; okundu isteği arkada gider, hatası gösterilmez (FR-43, FR-45).
  void _open(AppNotification notification) {
    // İnternet yokken yazma isteği gönderilmez (FR-63).
    if (!_list.isOffline) unawaited(_list.markRead(notification));
    final target = notificationTarget(notification, widget.role);
    if (target != null) context.push(target);
  }

  Future<void> _markRead(AppNotification notification) async =>
      _showError(await _list.markRead(notification));

  Future<void> _markAllRead(int unread) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Bütün bildirimler okundu yapılsın mı?',
      message:
          '$unread okunmamış bildirim okundu olarak işaretlenir. '
          'Bu işlem geri alınamaz.',
      confirmLabel: 'Okundu yap',
    );
    if (!confirmed || !mounted) return;
    final error = await _list.markAllRead();
    if (!mounted) return;
    error == null
        ? showSuccessMessage(context, 'Bütün bildirimler okundu')
        : _showError(error);
  }

  void _showError(AppException? error) {
    // Oturum bittiyse açıklama zaten giriş ekranında gösterilir.
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (mounted) showMessage(context, error.message);
  }

  Future<void> _openMenu(AppNotification notification) => showAppSheet<void>(
    context: context,
    title: notification.title,
    builder: (sheet) => Column(
      children: [
        if (!notification.isRead)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AppIcons.markEmailRead),
            title: const Text('Okundu yap'),
            onTap: () {
              Navigator.pop(sheet);
              _markRead(notification);
            },
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(AppIcons.delete),
          title: const Text('Sil'),
          onTap: () {
            Navigator.pop(sheet);
            _delete(notification);
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = context.watch<NotificationListProvider>();
    final unread = context.watch<NotificationBadgeProvider>().unread;
    final now = context.read<Clock>()();
    return Scaffold(
      appBar: AlignedAppBar(
        title: Text(AppSection.notifications.label(widget.role)),
        actions: [
          IconButton(
            onPressed: unread == 0 || list.isOffline
                ? null
                : () => _markAllRead(unread),
            tooltip: 'Tümünü okundu yap',
            icon: const Icon(AppIcons.markEmailRead),
          ),
        ],
      ),
      body: PagedListView(
        list: list,
        module: AppModule.general,
        scrollController: _scroll,
        filterBar: _FilterBar(
          unreadOnly: list.unreadOnly,
          isOffline: list.isOffline,
          onChanged: list.setUnreadOnly,
        ),
        totalText: list.unreadOnly
            ? '${list.total} okunmamış bildirim'
            : '${list.total} bildirim',
        sectionOf: (notification) =>
            DateGroup.of(notification.createdAt, now).label,
        empty: _emptyInfo(list),
        itemBuilder: (notification) => NotificationTile(
          key: ValueKey(notification.id),
          notification: notification,
          now: now,
          onOpen: () => _open(notification),
          onMenu: list.isOffline ? null : () => _openMenu(notification),
          onDelete: list.isOffline ? null : () => _delete(notification),
        ),
      ),
    );
  }

  EmptyListInfo _emptyInfo(NotificationListProvider list) => list.unreadOnly
      ? EmptyListInfo(
          icon: AppIcons.notifications,
          message: 'Okunmamış bildiriminiz yok',
          hint: 'Okuduğunuz bildirimler "Tümü" altında durur.',
          action: FilledButton.tonal(
            onPressed: () => list.setUnreadOnly(false),
            child: const Text('Tümünü göster'),
          ),
        )
      : EmptyListInfo(
          icon: AppIcons.notifications,
          message: 'Bildiriminiz yok',
          // Talep yalnızca atama yapılabilen rollere atanır.
          hint: can(widget.role, AppAction.ticketAssign)
              ? 'Size bir talep atandığında veya cihaz verildiğinde burada '
                    'görünür.'
              : 'Talebiniz güncellendiğinde veya size cihaz verildiğinde '
                    'burada görünür.',
        );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.unreadOnly,
    required this.isOffline,
    required this.onChanged,
  });

  final bool unreadOnly;

  /// Kapalı süzgeç yalnızca "Okunmamış"tır; "Tümü" saklanan listedir (FR-63).
  final bool isOffline;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSizes.screenPadding,
      AppSizes.sm,
      AppSizes.screenPadding,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSizes.sm,
          children: [
            for (final (value, label) in const [
              (false, 'Tümü'),
              (true, 'Okunmamış'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: unreadOnly == value,
                onSelected: isOffline && value ? null : (_) => onChanged(value),
              ),
          ],
        ),
        if (isOffline) const OfflineFilterNote(hasSearch: false),
      ],
    ),
  );
}
