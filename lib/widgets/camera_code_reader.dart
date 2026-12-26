import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/app_icons.dart';
import 'async_view.dart';
import 'scan_frame.dart';

/// Okunan kodu bildiren widget'ı üretir. Aynı kod art arda gelebilir; ekleyen ekran ayıklar.
typedef CodeReaderBuilder = Widget Function({
  required ValueChanged<String> onCode,
});

/// Arka kamerayla QR ve barkod okur (FR-62). Ağaçtan çıkınca ve uygulama arka plana geçince paket
/// kamerayı kendisi kapatır.
class CameraCodeReader extends StatefulWidget {
  const CameraCodeReader({super.key, required this.onCode});

  final ValueChanged<String> onCode;

  @override
  State<CameraCodeReader> createState() => _CameraCodeReaderState();
}

class _CameraCodeReaderState extends State<CameraCodeReader> {
  /// Değişince okuyucu baştan kurulur ve izin yeniden istenir.
  int _attempt = 0;

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes.map((b) => b.rawValue).nonNulls.firstOrNull;
    if (code != null) widget.onCode(code);
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    key: ValueKey(_attempt),
    onDetect: _onDetect,
    // Yalnızca kamera çalışırken görünür; izin hatasının üstüne çizilmez.
    overlayBuilder: (context, constraints) => const ScanFrame(),
    placeholderBuilder: (context) =>
        const Center(child: CircularProgressIndicator()),
    errorBuilder: (context, error) => StatusMessage(
      icon: AppIcons.noPhotography,
      message: cameraErrorMessage(error.errorCode),
      action: TextButton(
        onPressed: () => setState(() => _attempt++),
        child: const Text('Kamerayı yeniden dene'),
      ),
    ),
  );
}

String cameraErrorMessage(MobileScannerErrorCode code) =>
    code == MobileScannerErrorCode.permissionDenied
    ? 'Kamera izni verilmedi. İzni telefonun ayarlarından açabilir veya kodu '
          'elle yazabilirsiniz.'
    : 'Kamera açılamadı. Kodu elle yazabilirsiniz.';
