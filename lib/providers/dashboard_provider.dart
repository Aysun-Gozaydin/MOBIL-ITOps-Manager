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
  }) : _repo = repository,
       _showsOrganization = can(role, AppAction.reportOverview);

  final ReportRepository _repo;
  final bool _showsOrganization;
  bool _disposed = false;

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
    try {
      await _fetch();
    } on AppException catch (e) {
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata olursa eski sayılar kalır ve hata döner.
  Future<AppException?> refresh() async {
    try {
      await _fetch();
      _notify();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  Future<void> _fetch() async {
    final bool isEmpty;
    if (_showsOrganization) {
      final summary = await _repo.fetchOrgSummary();
      _organization = summary;
      isEmpty = summary.isEmpty;
    } else {
      final summary = await _repo.fetchMySummary();
      _mine = summary;
      isEmpty = summary.isEmpty;
    }
    _status = isEmpty ? ViewStatus.empty : ViewStatus.data;
  }

  /// Cevap, ekran kapandıktan sonra gelebilir.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
