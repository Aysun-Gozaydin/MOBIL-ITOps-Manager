import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';

/// Bir formun gönderim durumu (docs/03 "Durum yönetimi", `isSubmitting`).
/// Form alanlarını ve parolayı tutmaz; yalnızca gönderimin nasıl gittiğini bilir.
class FormSubmitProvider extends ChangeNotifier {
  FormSubmitProvider({this.wakeNoticeAfter = const Duration(seconds: 5)});

  /// Bu süreyi geçen gönderimde "Sunucu uyanıyor" mesajı gösterilir.
  final Duration wakeNoticeAfter;

  bool _isSubmitting = false;
  bool _isWaking = false;
  AppException? _error;
  Timer? _wakeTimer;
  bool _disposed = false;

  bool get isSubmitting => _isSubmitting;
  bool get isWaking => _isWaking;

  /// Son gönderimin hatası.
  AppException? get error => _error;

  /// Backend'in bu alan için verdiği hata (NFR-03).
  String? fieldError(String field) => _error?.fieldErrors[field];

  /// [action]'ı çalıştırır; başarılıysa true döner.
  /// Gönderim sürerken gelen ikinci çağrı yok sayılır (çift dokunma).
  Future<bool> submit(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _error = null;
    _wakeTimer = Timer(wakeNoticeAfter, () {
      _isWaking = true;
      _notify();
    });
    _notify();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      _error = e;
      return false;
    } on Object {
      _error = const AppException.server();
      return false;
    } finally {
      _wakeTimer?.cancel();
      _isSubmitting = false;
      _isWaking = false;
      _notify();
    }
  }

  /// Kullanıcı alanı düzeltmeye başlayınca eski hata kalkar.
  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _wakeTimer?.cancel();
    super.dispose();
  }
}
