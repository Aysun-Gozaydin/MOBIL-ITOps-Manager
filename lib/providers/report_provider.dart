import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';

/// Raporlar ekranında tek sekmenin durumu. Her sekme kendi örneğini kullanır, böylece birinin
/// hatası diğerini etkilemez (K17).
class ReportProvider<T> extends ChangeNotifier {
  ReportProvider({required this._fetch, required this._isEmpty});

  final Future<T> Function() _fetch;
  final bool Function(T report) _isEmpty;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  T? _report;

  ViewStatus get status => _status;
  AppException? get error => _error;

  /// [status] `data` iken doludur.
  T? get report => _report;

  /// İlk yükleme ve "Tekrar dene".
  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      _show(await _fetch());
    } on AppException catch (e) {
      _status = ViewStatus.error;
      _error = e;
      _notify();
    }
  }

  /// Aşağı çekerek yenileme. Hata olursa eski grafikler kalır ve hata döner.
  Future<AppException?> refresh() async {
    try {
      _show(await _fetch());
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  void _show(T report) {
    _report = report;
    _status = _isEmpty(report) ? ViewStatus.empty : ViewStatus.data;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
