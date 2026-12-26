import 'package:flutter/material.dart';

import '../../core/app_icons.dart';
import '../../core/app_info.dart';
import '../../core/app_theme.dart';
import '../../widgets/app_mark.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/section_card.dart';

/// Sürüm, proje bilgisi ve açık kaynak lisansları (FR-70). İstek göndermez.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Hakkında')),
      body: FormBody(
        children: [
          Column(
            spacing: AppSizes.sm,
            children: [
              AppMark(color: theme.colorScheme.primary),
              Text(AppInfo.name, style: theme.textTheme.titleLarge),
              Text(
                'Sürüm ${AppInfo.version}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SectionCard(
            title: 'Proje',
            children: [
              Text(AppInfo.purpose),
              _InfoRow(label: 'Geliştirici', value: AppInfo.developer),
              _InfoRow(label: 'Ders', value: AppInfo.course),
            ],
          ),
          const SectionCard(
            title: 'Kullanılan teknolojiler',
            children: [
              _InfoRow(label: 'Mobil', value: 'Flutter, Dart'),
              _InfoRow(label: 'Sunucu', value: 'Spring Boot, PostgreSQL'),
              _InfoRow(label: 'Yazı tipi', value: 'Inter'),
              _InfoRow(label: 'İkonlar', value: 'Material Symbols Rounded'),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: AppInfo.name,
              applicationVersion: AppInfo.version,
            ),
            icon: const Icon(AppIcons.info),
            label: const Text('Açık kaynak lisansları'),
          ),
        ],
      ),
    );
  }
}

/// Başlık üstte, değer altta: büyük yazıda yan yana sıkışmaz.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
