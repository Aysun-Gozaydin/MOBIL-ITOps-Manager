import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../core/view_status.dart';
import '../models/dashboard_summary.dart';
import '../models/enums.dart';
import '../repositories/report_repository.dart';

/// Ana sayfanın durumu (docs/modules/dashboard.md). Ekran açık kaldıkça yaşar.
/// Rolün yetkisine göre ya kurum özetini ya da kullanıcının kendi özetini tutar.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    required ReportRepository repository,
    required UserRole role,
    required this._changes,
  }) : _repo = repository,
       _showsOrganization = can(role, AppAction.reportOverview) {
    _changes.addListener(_onRecordChanged);
  }

  final ReportRepository _repo;
  final bool _showsOrganization;

  /// Sayıları etkileyebilecek kayıt değişiklikleri (iş kuralı 8).
  final Listenable _changes;
  bool _disposed = false;

  /// Son istekten sonra bir kayıt değişti mi?
  bool _isStale = false;
  bool _isVisible = false;
  int _activeRequests = 0;

  /// Son isteğin numarası; daha eski istekten geç gelen cevap yok sayılır.
  int _requestId = 0;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  MySummary? _mine;
  OrgSummary? _organization;

  ViewStatus get status => _status;
  AppException? get error => _error;

  /// EMPLOYEE özeti (FR-10); kurum özeti gösteriliyorsa null.
  MySummary? get mine => _mine;

  /// ADMIN ve IT_STAFF özeti (FR-11); kendi özeti gösteriliyorsa null.
  OrgSummary? get organization => _organization;

  /// İlk yükleme ve "Tekrar dene".
  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    final id = ++_requestId;
    try {
      await _fetch(id);
    } on AppException catch (e) {
      if (id != _requestId) return;
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata olursa eski sayılar kalır ve hata döner.
  Future<AppException?> refresh() async {
    final id = ++_requestId;
    try {
      await _fetch(id);
      _notify();
      return null;
    } on AppException catch (e) {
      return id == _requestId ? e : null;
    }
  }

  /// Ana sayfa göründü veya başka bir sayfanın arkasında kaldı. Görününce, arada bir kayıt
  /// değiştiyse sayılar yenilenir; değişmediyse istek gitmez.
  void setVisible(bool value) {
    if (value == _isVisible) return;
    _isVisible = value;
    _refreshIfStale();
  }

  void _onRecordChanged() {
    _isStale = true;
    _refreshIfStale();
  }

  /// Hata gösterilmez: eski sayılar kalır, sonraki dönüşte yeniden denenir.
  void _refreshIfStale() {
    if (_isStale && _isVisible && !_disposed && _activeRequests == 0) refresh();
  }

  Future<void> _fetch(int id) async {
    final wasStale = _isStale;
    _isStale = false;
    _activeRequests++;
    var succeeded = false;
    try {
      final MySummary? mine;
      final OrgSummary? organization;
      final bool isEmpty;
      if (_showsOrganization) {
        mine = null;
        organization = await _repo.fetchOrgSummary();
        isEmpty = organization.isEmpty;
      } else {
        organization = null;
        mine = await _repo.fetchMySummary();
        isEmpty = mine.isEmpty;
      }
      succeeded = true;
      if (id != _requestId) return;
      _mine = mine;
      _organization = organization;
      _error = null;
      _status = isEmpty ? ViewStatus.empty : ViewStatus.data;
    } finally {
      _activeRequests--;
      if (succeeded) {
        // İstek sürerken yeni bir kayıt değiştiyse gelen sayı eskimiş olabilir.
        _refreshIfStale();
      } else {
        _isStale = _isStale || wasStale;
      }
    }
  }

  /// Cevap, ekran kapandıktan sonra gelebilir.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onRecordChanged);
    super.dispose();
  }
}
