import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';

/// Zaman çizelgesinin bir olayı. Modüller kendi verisini buna çevirir.
class TimelineEntry {
  const TimelineEntry({
    required this.icon,
    required this.title,
    required this.time,
    this.details = const [],
    this.actor,
    this.tone = StatusTone.active,
  });

  final IconData icon;
  final String title;
  final DateTime time;
  final List<String> details;

  /// İşlemi yapan kişi.
  final String? actor;
  final StatusTone tone;
}

/// Dikey çizgi üzerinde olaylar; sıra verildiği gibidir (FR-21, FR-31).
class AppTimeline extends StatelessWidget {
  const AppTimeline({super.key, required this.entries});

  final List<TimelineEntry> entries;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, entry) in entries.indexed)
        _TimelineRow(entry, isLast: index == entries.length - 1),
    ],
  );
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow(this.entry, {required this.isLast});

  final TimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final (background, foreground) = theme.extension<StatusColors>()!.of(
      entry.tone,
    );
    return MergeSemantics(
      child: CustomPaint(
        painter: isLast ? null : _LinePainter(theme.colorScheme.outlineVariant),
        child: Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : AppSizes.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSizes.lg,
            children: [
              Container(
                width: AppSizes.xxl,
                height: AppSizes.xxl,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  entry.icon,
                  size: AppSizes.iconSmall,
                  color: foreground,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.title, style: text.titleSmall),
                    for (final detail in entry.details)
                      Text(detail, style: text.bodyMedium),
                    Text(
                      [formatDateTime(entry.time), ?entry.actor].join(' · '),
                      style: text.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// İkonun altından sonraki olaya inen çizgi.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
    const Offset(AppSizes.lg, AppSizes.xxl),
    Offset(AppSizes.lg, size.height),
    Paint()
      ..color = color
      ..strokeWidth = AppSizes.stroke,
  );

  @override
  bool shouldRepaint(_LinePainter old) => old.color != color;
}
