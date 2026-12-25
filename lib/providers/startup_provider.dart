import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../repositories/health_repository.dart';

enum StartupStatus { notConfigured, checking, waking, ready, error }

/// Açılış kontrolü (docs/03 "Sunucunun uyanması" ve "Oturum ve token saklama"):
/// 1. `GET /api/health` çağrılır.
/// 2. [wakeNoticeAfter] (5 sn) içinde cevap yoksa durum [StartupStatus.waking] olur.
/// 3. En fazla [timeout] (120 sn) beklenir; sonra `network` hatası.
/// 4. Sunucu hazırsa [restoreSession] saklı oturumu sınar (FR-06); sonucu router yönlendirir.
class StartupProvider extends ChangeNotifier {
  StartupProvider({
    required HealthRepository repository,
    required bool isConfigured,
    required this.restoreSession,
    this.wakeNoticeAfter = const Duration(seconds: 5),
    this.timeout = HealthRepository.wakeTimeout,
  }) : _repo = repository,
       _configured = isConfigured;

  final HealthRepository _repo;
  final bool _configured;

  /// Saklı oturumu sınar; ağ veya sunucu hatasında AppException fırlatır.
  final Future<void> Function() restoreSession;

  final Duration wakeNoticeAfter;
  final Duration timeout;

  StartupStatus _status = StartupStatus.checking;
  AppException? _error;
  int _elapsedSeconds = 0;

  Timer? _wakeTimer;
  Timer? _ticker;
  int _attempt = 0;
  bool _disposed = false;

  StartupStatus get status => _status;
  AppException? get error => _error;

  /// Kontrol başlayalı geçen saniye (uyanma ekranında gösterilir).
  int get elapsedSeconds => _elapsedSeconds;

  /// Kontrolü başlatır; "Tekrar dene" de bunu çağırır.
  Future<void> check() async {
    if (!_configured) {
      _status = StartupStatus.notConfigured;
      _notify();
      return;
    }

    final attempt = ++_attempt;
    _cancelTimers();
    _status = StartupStatus.checking;
    _error = null;
    _elapsedSeconds = 0;
    _notify();

    _wakeTimer = Timer(wakeNoticeAfter, () {
      if (_status == StartupStatus.checking) {
        _status = StartupStatus.waking;
        _notify();
      }
    });
    // Geçen süre saniyede bir artırılır (ekranda "45 sn" gibi gösterilir).
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      _notify();
    });

    try {
      final health = await _repo
          .fetchHealth(receiveTimeout: timeout)
          .timeout(
            timeout,
            onTimeout: () => throw const AppException.network(),
          );
      if (attempt != _attempt) return; // daha yeni bir deneme başladı
      if (!health.isUp) throw const AppException.server();
      await restoreSession();
      if (attempt != _attempt) return;
      _status = StartupStatus.ready;
    } on AppException catch (e) {
      if (attempt != _attempt) return;
      _error = e;
      _status = StartupStatus.error;
    } finally {
      if (attempt == _attempt) {
        _cancelTimers();
        _notify();
      }
    }
  }

  void _cancelTimers() {
    _wakeTimer?.cancel();
    _ticker?.cancel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    super.dispose();
  }
}
