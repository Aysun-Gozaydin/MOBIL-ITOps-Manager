import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_exception.dart';
import '../../../core/app_haptics.dart';
import '../../../core/app_icons.dart';
import '../../../core/app_theme.dart';
import '../../../models/asset.dart';
import '../../../providers/paged_list_provider.dart';
import '../../../repositories/asset_repository.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/form_widgets.dart';
import '../../../widgets/module_badge.dart';
import '../../../widgets/skeleton.dart';

/// Talebe bağlanacak cihazı seçtirir (FR-30). [inAllAssets] false ise yalnızca kullanıcının
/// kendi cihazları listelenir; çalışanda bütün cihazların ucu hiç çağrılmaz.
Future<AssetListItem?> showAssetPicker(
  BuildContext context, {
  required AssetRepository repository,
  required bool inAllAssets,
}) => showAppSheet<AssetListItem>(
  context: context,
  title: 'Cihaz seç',
  builder: (_) => _AssetPicker(
    canSearch: inAllAssets,
    load: (query) async => inAllAssets
        ? (await repository.fetchAssets(query: query)).content
        : await repository.fetchMyAssets(),
  ),
);

class _AssetPicker extends StatefulWidget {
  const _AssetPicker({required this.canSearch, required this.load});

  final bool canSearch;
  final Future<List<AssetListItem>> Function(String query) load;

  @override
  State<_AssetPicker> createState() => _AssetPickerState();
}

class _AssetPickerState extends State<_AssetPicker> {
  final _search = TextEditingController();
  Timer? _timer;
  List<AssetListItem>? _assets;
  AppException? _error;

  /// Son isteğin numarası; geç gelen eski cevap yok sayılır.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _assets = null;
      _error = null;
    });
    try {
      final assets = await widget.load(_search.text);
      if (mounted && id == _requestId) setState(() => _assets = assets);
    } on AppException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    }
  }

  void _searchLater(String _) {
    _timer?.cancel();
    _timer = Timer(PagedListProvider.searchDelay, _load);
  }

  @override
  Widget build(BuildContext context) {
    final assets = _assets;
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        if (widget.canSearch)
          AppSearchBar.field(
            hint: 'Cihaz ara…',
            helper: 'Etiket, marka, model, seri no veya sahibi',
            controller: _search,
            onChanged: _searchLater,
          ),
        if (error != null) ...[
          MessageBox(message: error.message, isError: true),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(AppIcons.refresh),
            label: const Text('Tekrar dene'),
          ),
        ] else if (assets == null)
          const AppSkeleton(
            child: Column(
              spacing: AppSizes.lg,
              children: [
                SkeletonBox(height: AppSizes.xxxl),
                SkeletonBox(height: AppSizes.xxxl),
                SkeletonBox(height: AppSizes.xxxl),
              ],
            ),
          )
        else if (assets.isEmpty)
          Text(
            widget.canSearch
                ? 'Aramanızla eşleşen cihaz yok'
                : 'Üzerinize zimmetli cihaz yok',
          )
        else
          for (final asset in assets)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconBox(
                icon: asset.specType.icon,
                colors: asset.specType.colors(Theme.of(context).brightness),
              ),
              title: Text(asset.title),
              subtitle: Text('${asset.assetTag} · ${asset.categoryName}'),
              onTap: () {
                AppHaptics.selection();
                Navigator.pop(context, asset);
              },
            ),
      ],
    );
  }
}
