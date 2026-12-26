import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_haptics.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../core/validators.dart';
import '../../models/asset.dart';
import '../../models/enums.dart';
import '../../providers/asset_scan_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../widgets/app_illustration.dart';
import '../../widgets/async_view.dart';
import '../../widgets/camera_code_reader.dart';
import '../../widgets/form_widgets.dart';

/// Ekran 22: QR / barkod okutarak veya kodu yazarak cihaz bulma (FR-62).
class AssetScanScreen extends StatelessWidget {
  const AssetScanScreen({super.key, this.startsWithTyping = false});

  /// Arama çubuğundan gelindiyse kodu elle yazma alanı odaklı açılır (FR-72).
  final bool startsWithTyping;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (context) => AssetScanProvider(
        repository: context.read<AssetRepository>(),
        role: role,
      ),
      child: _AssetScanView(startsWithTyping: startsWithTyping),
    );
  }
}

class _AssetScanView extends StatefulWidget {
  const _AssetScanView({required this.startsWithTyping});

  final bool startsWithTyping;

  @override
  State<_AssetScanView> createState() => _AssetScanViewState();
}

class _AssetScanViewState extends State<_AssetScanView> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  /// Yazmak için gelen kullanıcıya kamera izni sorulmaz; kamerayı isterse kendisi açar.
  late bool _usesCamera = !widget.startsWithTyping;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open(Future<AssetListItem?> search) async {
    final asset = await search;
    if (asset == null || !mounted) return;
    AppHaptics.success();
    // Okutma ekranının yerine açılır: geri tuşu listeye döner.
    context.pushReplacement(
      '${AppSection.assets.route}/${asset.id}',
      extra: asset.specType.name,
    );
  }

  void _searchTyped() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _open(context.read<AssetScanProvider>().search(_code.text));
  }

  @override
  Widget build(BuildContext context) {
    final scan = context.watch<AssetScanProvider>();
    final screen = MediaQuery.sizeOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('QR / barkod okut')),
      body: FormBody(
        children: [
          if (_usesCamera)
            const Text(
              'Cihazın üzerindeki etiketi kameraya gösterin.',
              textAlign: TextAlign.center,
            ),
          // Bütün durumlar aynı kutudadır: kamera kapanınca ekran kaymaz.
          if (_usesCamera || scan.status != AssetScanStatus.reading)
            SizedBox(
              // Yatay ekranda elle yazma alanı da yakında kalsın.
              height: math.min(screen.width, math.max(280, screen.height / 2)),
              child: scan.status == AssetScanStatus.reading
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      child: context.read<CodeReaderBuilder>()(
                        onCode: (code) => _open(scan.onRead(code)),
                      ),
                    )
                  : _ScanResult(
                      scan: scan,
                      onRetry: () => _open(scan.search(scan.code)),
                    ),
            ),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _code,
              autofocus: widget.startsWithTyping,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              onFieldSubmitted: (_) => _searchTyped(),
              validator: (v) =>
                  Validators.required(v, 'Kod zorunludur') ??
                  Validators.maxLength(
                    v,
                    AssetRepository.maxCodeLength,
                    'Kod en fazla ${AssetRepository.maxCodeLength} karakter',
                  ),
              decoration: const InputDecoration(
                labelText: 'Kodu elle yaz',
                helperText: 'Demirbaş etiketi veya seri numarası',
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: scan.status == AssetScanStatus.searching
                ? null
                : _searchTyped,
            icon: const Icon(AppIcons.search),
            label: const Text('Cihazı bul'),
          ),
          if (!_usesCamera)
            OutlinedButton.icon(
              onPressed: () {
                FocusScope.of(context).unfocus();
                setState(() => _usesCamera = true);
              },
              icon: const Icon(AppIcons.qrCodeScanner),
              label: const Text('Kamerayla okut'),
            ),
        ],
      ),
    );
  }
}

/// Kamera kapalıyken görünen kısım: aranıyor, bulunamadı veya hata.
class _ScanResult extends StatelessWidget {
  const _ScanResult({required this.scan, required this.onRetry});

  final AssetScanProvider scan;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => switch (scan.status) {
    AssetScanStatus.notFound => StatusMessage(
      icon: AppIcons.searchOff,
      illustration: IllustrationKind.noResults,
      message:
          '${scan.searchesAll ? 'Bu koda ait cihaz bulunamadı' : 'Üzerinize '
                    'zimmetli cihazlar arasında bu kod yok'}\n${scan.code}',
      action: FilledButton.tonal(
        onPressed: scan.restart,
        child: const Text('Yeniden okut'),
      ),
    ),
    AssetScanStatus.error => StatusMessage(
      icon: AppIcons.error,
      message: scan.error!.message,
      isError: true,
      action: FilledButton.tonal(
        onPressed: onRetry,
        child: const Text('Tekrar dene'),
      ),
    ),
    _ => const Center(child: CircularProgressIndicator()),
  };
}
