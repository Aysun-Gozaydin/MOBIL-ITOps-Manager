import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_router.dart';
import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../core/maintenance_rules.dart';
import '../../../core/permissions.dart';
import '../../../models/asset.dart';
import '../../../models/asset_specs.dart';
import '../../../models/enums.dart';
import '../../../widgets/card_action.dart';
import '../../../widgets/info_row.dart';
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
    final assignment = _Section(
      AppIcons.assignmentInd,
      'Zimmet',
      [
        ('Sahibi', asset.holderName),
        ('Veriliş', _dateTime(asset.assignedAt)),
        if (asset.activeAssignmentId != null)
          ('Teslim onayı', _dateTime(asset.acknowledgedAt) ?? 'Bekliyor'),
      ],
      emptyText: 'Kimseye zimmetli değil',
      // Çubukta "İade al" durduğu için durumun neden değişmediği burada yazar.
      note:
          asset.status == AssetStatus.assigned &&
              can(role, AppAction.assetChangeStatus)
          ? statusLockReason(asset.status)
          : null,
      footer: switch (asset.activeAssignmentId) {
        final id? => CardAction(
          label: 'Zimmet detayını aç',
          icon: AppIcons.chevronRight,
          onPressed: () => context.push(AppRoutes.assignment(id)),
        ),
        null => null,
      },
    );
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
    final showMaintenance = can(role, AppAction.maintenanceView);
    final maintenance = SectionCard(
      title: 'Bakım',
      icon: AppIcons.build,
      module: AppModule.assets,
      footer: Column(
        children: [
          CardAction(
            label: 'Bakım kayıtları',
            icon: AppIcons.chevronRight,
            onPressed: () => context.push(AppRoutes.maintenanceOf(asset.id)),
          ),
          if (canPlanMaintenance(role, asset.status))
            CardAction(
              label: 'Bakım planla',
              icon: AppIcons.chevronRight,
              onPressed: () =>
                  context.push(AppRoutes.maintenanceNewFor(asset.id)),
            ),
        ],
      ),
      children: const [],
    );
    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([
        general,
        specs,
        assignment,
        if (showMaintenance) maintenance,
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
            if (showMaintenance) maintenance,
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
    this.note,
    this.footer,
  });

  final IconData icon;
  final String title;
  final List<(String, String?)> rows;
  final String? emptyText;
  final Widget? action;

  /// Satırların altındaki küçük açıklama.
  final String? note;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final filled = [
      for (final (label, value) in rows)
        if (value != null && value.isNotEmpty) (label, value),
    ];
    return SectionCard(
      title: title,
      icon: icon,
      module: AppModule.assets,
      footer: footer,
      children: [
        if (filled.isEmpty && emptyText != null) Text(emptyText!),
        for (final (label, value) in filled)
          InfoRow(label: label, value: value),
        if (note != null)
          Text(note!, style: Theme.of(context).textTheme.bodySmall),
        ?action,
      ],
    );
  }
}
