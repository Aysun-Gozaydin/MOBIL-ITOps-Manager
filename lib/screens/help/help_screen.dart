import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_icons.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/async_view.dart';
import '../../widgets/centered_content.dart';
import 'help_topics.dart';

/// Role göre sık sorulan sorular (FR-69). İstek göndermez, internetsiz açılır.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(_search.clear);

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    final topics = searchHelp(role, _search.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Yardım')),
      body: SafeArea(
        child: CenteredContent(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSizes.screenPadding),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Sorularda ara',
                    prefixIcon: const Icon(AppIcons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Aramayı temizle',
                            onPressed: _clear,
                            icon: const Icon(AppIcons.close),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: topics.isEmpty
                    ? StatusMessage(
                        icon: AppIcons.searchOff,
                        illustration: IllustrationKind.noResults,
                        message: 'Bu konuda bir soru yok',
                        hint: 'Başka bir sözcükle arayın.',
                        action: FilledButton.tonal(
                          onPressed: _clear,
                          child: const Text('Aramayı temizle'),
                        ),
                      )
                    : _TopicList(topics: topics),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicList extends StatelessWidget {
  const _TopicList({required this.topics});

  final List<HelpTopic> topics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        0,
        AppSizes.screenPadding,
        AppSizes.xl,
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              for (final topic in topics)
                ExpansionTile(
                  // Arama listeyi daraltınca açık soru başka soruya geçmesin.
                  key: ValueKey(topic.question),
                  shape: const Border(),
                  title: Text(
                    topic.question,
                    style: theme.textTheme.titleSmall,
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSizes.lg,
                    0,
                    AppSizes.lg,
                    AppSizes.lg,
                  ),
                  children: [
                    Text(
                      topic.answer,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        OutlinedButton.icon(
          onPressed: () => context.push(AppRoutes.intro),
          icon: const Icon(AppIcons.info),
          label: const Text('Tanıtımı yeniden göster'),
        ),
      ],
    );
  }
}
