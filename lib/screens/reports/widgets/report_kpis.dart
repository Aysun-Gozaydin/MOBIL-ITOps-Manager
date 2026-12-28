import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/animated_count.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/module_badge.dart';

/// Sekmenin üstündeki özet kutusu. Ana sayfadaki `StatCard` ile aynı dildedir: ikon kutusu, sayı,
/// başlık. Dokunulmaz, bu yüzden oku yoktur.
class ReportKpi extends StatelessWidget {
  const ReportKpi({
    super.key,
    required this.icon,
    required this.title,
    required int this.count,
    this.note,
    this.tone,
    this.isAlert = false,
  }) : amount = null;

  const ReportKpi.money({
    super.key,
    required this.icon,
    required this.title,
    required num this.amount,
    this.note,
  }) : count = null,
       tone = null,
       isAlert = false;

  final IconData icon;
  final String title;
  final int? count;
  final num? amount;
  final String? note;

  /// Bir durumu sayan kutuda ikon, durum etiketinin rengindedir; yoksa modül renginde.
  final StatusTone? tone;

  /// Sorun bildiren sayı; 0'dan büyükse uyarı rengi alır.
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = context.moduleColors(AppModule.reports);
    return MergeSemantics(
      child: AppCard(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.sm + AppSizes.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(
                icon: icon,
                colors: tone == null
                    ? (palette.container, palette.onContainer)
                    : theme.extension<StatusColors>()!.of(tone!),
              ),
              const SizedBox(height: AppSizes.sm),
              // Uzun tutar dar kutuda taşmak yerine küçülür.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: amount != null
                    ? Text(
                        formatMoney(amount!),
                        style: theme.textTheme.titleMedium,
                      )
                    : AnimatedCount(
                        value: count!,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: isAlert && count! > 0 ? colors.error : null,
                        ),
                      ),
              ),
              Text(title, style: theme.textTheme.labelMedium),
              if (note != null)
                Text(
                  note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kutular tek satırda, eşit en ve boyda.
class ReportKpiRow extends StatelessWidget {
  const ReportKpiRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [for (final child in children) Expanded(child: child)],
    ),
  );
}
