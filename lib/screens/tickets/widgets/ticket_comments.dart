import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../core/validators.dart';
import '../../../models/enums.dart';
import '../../../models/ticket.dart';
import '../../../models/user.dart';
import '../../../providers/ticket_detail_provider.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/section_card.dart';
import 'ticket_errors.dart';

/// Yorumlar, yazma alanı ve silme (FR-32, FR-33). Kapalı talepte yalnızca okunur.
class TicketComments extends StatelessWidget {
  const TicketComments({super.key, required this.detail, required this.user});

  final TicketDetail detail;
  final User user;

  Future<void> _delete(BuildContext context, TicketComment comment) async {
    final provider = context.read<TicketDetailProvider>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Yorum silinsin mi?',
      message: 'Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    AppHaptics.warning();
    final error = await provider.deleteComment(comment.id);
    if (!context.mounted) return;
    if (error == null) {
      showMessage(context, 'Yorum silindi');
    } else {
      await showTicketError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = detail.ticket.status;
    final comments = detail.comments;
    final isBusy = context.select<TicketDetailProvider, bool>(
      (provider) => provider.isChanging,
    );
    return SectionCard(
      title: comments.isEmpty ? 'Yorumlar' : 'Yorumlar (${comments.length})',
      icon: AppIcons.chatBubble,
      module: AppModule.tickets,
      spacing: AppSizes.lg,
      children: [
        if (comments.isEmpty) const Text('Henüz yorum yok'),
        for (final comment in comments)
          _Comment(
            key: ValueKey(comment.id),
            comment: comment,
            onDelete: canDeleteComment(user, comment, status)
                ? (isBusy ? null : () => _delete(context, comment))
                : null,
            canDelete: canDeleteComment(user, comment, status),
          ),
        if (status == TicketStatus.closed)
          Text(
            'Kapalı talebe yorum yazılamaz',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          const _CommentField(),
      ],
    );
  }
}

class _Comment extends StatelessWidget {
  const _Comment({
    super.key,
    required this.comment,
    required this.canDelete,
    required this.onDelete,
  });

  final TicketComment comment;
  final bool canDelete;

  /// Başka istek sürerken null: düğme görünür ama kilitlidir.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        ExcludeSemantics(
          child: InitialsAvatar(
            name: comment.authorName,
            module: AppModule.tickets,
          ),
        ),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(comment.authorName, style: text.titleSmall),
                Text(
                  [
                    ?comment.authorRole?.label,
                    formatDateTime(comment.createdAt),
                  ].join(' · '),
                  style: text.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Text(comment.body, style: text.bodyMedium),
              ],
            ),
          ),
        ),
        if (canDelete)
          IconButton(
            tooltip: 'Yorumu sil',
            onPressed: onDelete,
            icon: const Icon(AppIcons.delete),
          ),
      ],
    );
  }
}

class _CommentField extends StatefulWidget {
  const _CommentField();

  @override
  State<_CommentField> createState() => _CommentFieldState();
}

class _CommentFieldState extends State<_CommentField> {
  static const _maxLength = 2000;

  final _body = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final error =
        Validators.required(_body.text, 'Yorum boş olamaz') ??
        Validators.maxLength(
          _body.text,
          _maxLength,
          'Yorum en fazla $_maxLength karakter',
        );
    setState(() => _error = error);
    if (error != null) return;
    final provider = context.read<TicketDetailProvider>();
    final failure = await provider.addComment(_body.text);
    if (!mounted) return;
    if (failure == null) {
      _body.clear();
      FocusScope.of(context).unfocus();
      AppHaptics.success();
    } else {
      // Metin alanda kalır; yorum sunucuya ulaşmışsa yenilenen talepte görünür.
      await showTicketError(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<TicketDetailProvider, bool>(
      (provider) => provider.isChanging,
    );
    return TextField(
      controller: _body,
      minLines: 1,
      maxLines: 5,
      readOnly: isBusy,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: InputDecoration(
        labelText: 'Yorum yaz',
        errorText: _error,
        suffixIcon: IconButton(
          tooltip: 'Yorumu gönder',
          onPressed: isBusy ? null : _send,
          icon: const Icon(AppIcons.send),
        ),
      ),
    );
  }
}
