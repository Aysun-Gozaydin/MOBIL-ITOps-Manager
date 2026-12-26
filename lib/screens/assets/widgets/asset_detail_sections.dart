import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/permissions.dart';
import '../../../models/asset.dart';
import '../../../models/asset_specs.dart';
import '../../../models/enums.dart';
import '../../../widgets/section_card.dart';
import 'asset_location_action.dart';
import 'asset_timeline_section.dart';

/// Cihaz detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class AssetDetailSections extends StatelessWidget {
  const AssetDetailSections({
    super.key,
    required this.asset,
    required this.role,
  });

  final AssetDetail asset;

  /// Satın alma, konum değiştirme ve yaşam döngüsü role göre görünür (FR-16, FR-20, FR-21).
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final general = _Section(AppIcons.info, 'Genel', [
      ('Etiket', asset.assetTag),
      ('Kategori', asset.categoryName),
      ('Seri no', asset.serialNumber),
      ('Fiziksel durum', asset.physicalCondition.label),
      ('Departman', asset.departmentName),
      ('Notlar', asset.notes),
    ]);
    final specs = _Section(asset.specType.icon, 'Teknik özellik', [
      for (final field in specFieldsOf(asset.specType))
        (field.label, field.display(asset.specs[field.key])),
    ], emptyText: 'Teknik özellik girilmemiş');
    final assignment = _Section(AppIcons.assignmentInd, 'Zimmet', [
      ('Sahibi', asset.holderName),
      ('Veriliş', _dateTime(asset.assignedAt)),
      if (asset.activeAssignmentId != null)
        ('Teslim onayı', _dateTime(asset.acknowledgedAt) ?? 'Bekliyor'),
    ], emptyText: 'Kimseye zimmetli değil');
    final location = asset.currentLocation;
    final place = _Section(
      AppIcons.locationOn,
      'Konum',
      [
        ('Bina', location?.building),
        ('Kat', location?.floor),
        ('Oda', location?.room),
        ('Not', location?.note),
      ],
      emptyText: 'Konum girilmemiş',
      action: can(role, AppAction.assetChangeLocation)
          ? const AssetLocationAction()
          : null,
    );
    final warranty = _Section(AppIcons.verifiedUser, 'Garanti', [
      ('Durum', asset.warrantyState.label),
      ('Başlangıç', _date(asset.warrantyStartDate)),
      ('Bitiş', _date(asset.warrantyEndDate)),
      ('Kalan süre', _daysLeft(asset.warrantyDaysLeft)),
    ]);
    final purchase = _Section(AppIcons.receiptLong, 'Satın alma ve maliyet', [
      ('Fiyat', _money(asset.purchasePrice)),
      ('Fatura', asset.invoiceNumber),
      ('Satın alma tarihi', _date(asset.purchaseDate)),
      ('Tedarikçi', asset.supplierName),
      ('Toplam bakım maliyeti', _money(asset.totalMaintenanceCost)),
    ], emptyText: 'Satın alma bilgisi girilmemiş');

    final showCosts = canSeeAssetCosts(role);
    final showTimeline = can(role, AppAction.assetTimeline);
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([
        general,
        specs,
        assignment,
        place,
        warranty,
        if (showCosts) purchase,
        if (showTimeline) const AssetTimelineSection(),
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(
          child: _column([general, specs, warranty, if (showCosts) purchase]),
        ),
        Expanded(
          child: _column([
            assignment,
            place,
            if (showTimeline) const AssetTimelineSection(),
          ]),
        ),
      ],
    );
  }

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSizes.lg,
    children: children,
  );

  static String? _date(DateTime? value) =>
      value == null ? null : formatDate(value);

  static String? _dateTime(DateTime? value) =>
      value == null ? null : formatDateTime(value);

  static String? _money(num? value) =>
      value == null ? null : formatMoney(value);

  static String? _daysLeft(int? days) => switch (days) {
    null => null,
    0 => 'Bugün bitiyor',
    < 0 => '${-days} gün önce bitti',
    _ => '$days gün',
  };
}

/// Etiket-değer satırları. Yalnızca dolu satırlar görünür; hiçbiri dolu değilse [emptyText] yazar.
class _Section extends StatelessWidget {
  const _Section(
    this.icon,
    this.title,
    this.rows, {
    this.emptyText,
    this.action,
  });

  final IconData icon;
  final String title;
  final List<(String, String?)> rows;
  final String? emptyText;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filled = [
      for (final (label, value) in rows)
        if (value != null && value.isNotEmpty) (label, value),
    ];
    return SectionCard(
      title: title,
      icon: icon,
      module: AppModule.assets,
      children: [
        if (filled.isEmpty && emptyText != null) Text(emptyText!),
        for (final (label, value) in filled)
          // Sesli okumada etiket ve değer tek cümle olarak okunur.
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: AppSizes.sm,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    label,
                    style: textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(value, style: textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        ?action,
      ],
    );
  }
}
