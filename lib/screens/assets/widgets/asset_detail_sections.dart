import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../core/formatters.dart';
import '../../../models/asset.dart';
import '../../../models/asset_specs.dart';

/// Cihaz detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05).
class AssetDetailSections extends StatelessWidget {
  const AssetDetailSections({
    super.key,
    required this.asset,
    required this.showCosts,
  });

  final AssetDetail asset;

  /// Satın alma ve maliyet bölümü; EMPLOYEE görmez (FR-16).
  final bool showCosts;

  @override
  Widget build(BuildContext context) {
    final general = _Section('Genel', [
      ('Etiket', asset.assetTag),
      ('Kategori', asset.categoryName),
      ('Seri no', asset.serialNumber),
      ('Fiziksel durum', asset.physicalCondition.label),
      ('Departman', asset.departmentName),
      ('Notlar', asset.notes),
    ]);
    final specs = _Section('Teknik özellik', [
      for (final field in specFieldsOf(asset.specType))
        (field.label, field.display(asset.specs[field.key])),
    ], emptyText: 'Teknik özellik girilmemiş');
    final assignment = _Section('Zimmet', [
      ('Sahibi', asset.holderName),
      ('Veriliş', _dateTime(asset.assignedAt)),
      if (asset.activeAssignmentId != null)
        ('Teslim onayı', _dateTime(asset.acknowledgedAt) ?? 'Bekliyor'),
    ], emptyText: 'Kimseye zimmetli değil');
    final location = asset.currentLocation;
    final place = _Section('Konum', [
      ('Bina', location?.building),
      ('Kat', location?.floor),
      ('Oda', location?.room),
      ('Not', location?.note),
    ], emptyText: 'Konum girilmemiş');
    final warranty = _Section('Garanti', [
      ('Durum', asset.warrantyState.label),
      ('Başlangıç', _date(asset.warrantyStartDate)),
      ('Bitiş', _date(asset.warrantyEndDate)),
      ('Kalan süre', _daysLeft(asset.warrantyDaysLeft)),
    ]);
    final purchase = _Section('Satın alma ve maliyet', [
      ('Fiyat', _money(asset.purchasePrice)),
      ('Fatura', asset.invoiceNumber),
      ('Satın alma tarihi', _date(asset.purchaseDate)),
      ('Tedarikçi', asset.supplierName),
      ('Toplam bakım maliyeti', _money(asset.totalMaintenanceCost)),
    ], emptyText: 'Satın alma bilgisi girilmemiş');

    if (MediaQuery.sizeOf(context).width < AppSizes.tabletBreakpoint) {
      return _column([
        general,
        specs,
        assignment,
        place,
        warranty,
        if (showCosts) purchase,
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.lg,
      children: [
        Expanded(
          child: _column([general, specs, warranty, if (showCosts) purchase]),
        ),
        Expanded(child: _column([assignment, place])),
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

/// Başlıklı kart. Yalnızca dolu satırlar görünür; hiçbiri dolu değilse [emptyText] yazar.
class _Section extends StatelessWidget {
  const _Section(this.title, this.rows, {this.emptyText});

  final String title;
  final List<(String, String?)> rows;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filled = [
      for (final (label, value) in rows)
        if (value != null && value.isNotEmpty) (label, value),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSizes.sm,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: textTheme.titleMedium),
            ),
            if (filled.isEmpty && emptyText != null) Text(emptyText!),
            for (final (label, value) in filled)
              // Sesli okumada etiket ve değer tek cümle olarak okunur.
              MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSizes.sm,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(label, style: textTheme.bodySmall),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(value, style: textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
