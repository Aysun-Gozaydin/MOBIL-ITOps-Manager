import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ticket_detail_provider.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/async_view.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/module_badge.dart';
import '../../widgets/priority_chip.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_chip.dart';
import 'widgets/ticket_action_bar.dart';
import 'widgets/ticket_sections.dart';

/// Ekran 12: Talep detayı, yorumlar ve durum geçmişi (FR-31 - FR-36).
class TicketDetailScreen extends StatelessWidget {
  const TicketDetailScreen({super.key, required this.ticketId, this.category});

  final int ticketId;

  /// Listeden gelen kategori: ikon kutusu detay yüklenmeden yerine uçar.
  final TicketCategory? category;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((a) => a.user);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (user == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => TicketDetailProvider(
        repository: context.read<TicketRepository>(),
        ticketId: ticketId,
      )..load(),
      child: _TicketDetailView(user: user, category: category),
    );
  }
}

class _TicketDetailView extends StatelessWidget {
  const _TicketDetailView({required this.user, required this.category});

  final User user;
  final TicketCategory? category;

  Future<void> _refresh(BuildContext context) async {
    final error = await context.read<TicketDetailProvider>().refresh();
    if (error == null || error.type == AppErrorType.sessionExpired) return;
    if (context.mounted) showMessage(context, error.message);
  }

  void _goBack(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppSection.tickets.route);

  Widget _badge(int ticketId, TicketCategory? shown) => ModuleBadge(
    module: AppModule.tickets,
    icon: (shown ?? TicketCategory.other).icon,
    heroId: ticketId,
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TicketDetailProvider>();
    final detail = provider.detail;
    final error = provider.error;
    final isUnreachable =
        error?.type == AppErrorType.notFound ||
        error?.type == AppErrorType.forbidden;
    return Scaffold(
      appBar: AppBar(title: Text('Talep #${provider.ticketId}')),
      bottomNavigationBar:
          detail != null && can(user.role, AppAction.ticketChangeStatus)
          ? TicketActionBar(detail: detail, user: user)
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
                badge: _badge(provider.ticketId, category),
              ),
              builder: (context) {
                final ticket = detail!.ticket;
                return AppRefresh(
                  module: AppModule.tickets,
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
                            module: AppModule.tickets,
                            leading: _badge(ticket.id, ticket.category),
                            title: ticket.title,
                            subtitle:
                                '#${ticket.id} · ${ticket.category.label} · '
                                '${ticket.type.label}',
                            footer: Wrap(
                              spacing: AppSizes.sm,
                              runSpacing: AppSizes.xs,
                              children: [
                                StatusChip.ticket(ticket.status),
                                PriorityChip(ticket.priority),
                              ],
                            ),
                          ),
                          TicketSections(detail: detail, user: user),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
