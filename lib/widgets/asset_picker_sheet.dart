import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_haptics.dart';
import '../models/asset.dart';
import '../models/enums.dart';
import '../repositories/asset_repository.dart';
import 'app_sheet.dart';
import 'module_badge.dart';
import 'search_picker.dart';

const _searchHint = 'Cihaz ara…';

/// Talebe veya bakıma bağlanacak cihazı seçtirir (FR-30, FR-38). [inAllAssets] false ise yalnızca kullanıcının
/// kendi cihazları listelenir; çalışanda bütün cihazların ucu hiç çağrılmaz. [disabledReasonOf]
/// metin dönerse cihaz pasif görünür ve nedeni yazar.
Future<AssetListItem?> showAssetPicker(
  BuildContext context, {
  required AssetRepository repository,
  required bool inAllAssets,
  String? Function(AssetListItem asset)? disabledReasonOf,
}) => showAppSheet<AssetListItem>(
  context: context,
  title: 'Cihaz seç',
  builder: (_) => SearchPicker<AssetListItem>(
    searchHint: inAllAssets ? _searchHint : null,
    searchHelper: 'Etiket, marka, model, seri no veya sahibi',
    load: (query) async => inAllAssets
        ? (await repository.fetchAssets(query: query)).content
        : await repository.fetchMyAssets(),
    emptyText: (_) => inAllAssets
        ? 'Aramanızla eşleşen cihaz yok'
        : 'Üzerinize zimmetli cihaz yok',
    rowOf: (asset) =>
        _AssetRow(asset: asset, disabledReason: disabledReasonOf?.call(asset)),
  ),
);

/// Zimmetlenecek cihazı seçtirir (FR-24): yalnızca müsait cihazlar. Backend ortak kullanımdakileri
/// ayıramadığı için onlar pasif görünür.
Future<AssetListItem?> showAvailableAssetPicker(
  BuildContext context, {
  required AssetRepository repository,
}) => showAppSheet<AssetListItem>(
  context: context,
  title: 'Müsait cihaz seç',
  builder: (_) => SearchPicker<AssetListItem>(
    searchHint: _searchHint,
    searchHelper: 'Etiket, marka, model veya seri no',
    load: (query) async => (await repository.fetchAssets(
      query: query,
      status: AssetStatus.available,
      // Panelde sonraki sayfa yoktur; pasif satırlar ilk 20'yi doldurmasın.
      size: AssetRepository.maxPageSize,
    )).content,
    emptyText: (query) => query.isEmpty
        ? 'Müsait cihaz yok'
        : 'Aramanızla eşleşen müsait cihaz yok',
    rowOf: (asset) => _AssetRow(
      asset: asset,
      disabledReason: asset.departmentId == null
          ? null
          : 'Ortak kullanımda, zimmetlenemez',
    ),
  ),
);

class _AssetRow extends StatelessWidget {
  const _AssetRow({required this.asset, this.disabledReason});

  final AssetListItem asset;

  /// Doluysa satır seçilemez ve nedeni yazar.
  final String? disabledReason;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    enabled: disabledReason == null,
    leading: DisabledFade(
      isDisabled: disabledReason != null,
      child: IconBox(
        icon: asset.specType.icon,
        colors: asset.specType.colors(Theme.of(context).brightness),
      ),
    ),
    title: Text(asset.title),
    subtitle: Text(
      ['${asset.assetTag} · ${asset.categoryName}', ?disabledReason].join('\n'),
    ),
    onTap: () {
      AppHaptics.selection();
      Navigator.pop(context, asset);
    },
  );
}
