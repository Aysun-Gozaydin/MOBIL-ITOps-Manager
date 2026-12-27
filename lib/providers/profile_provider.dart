import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../repositories/employee_repository.dart';
import 'auth_provider.dart';

/// Profil ekranının durumu (FR-53). Kişi bilgisi oturumdadır; burada yalnızca oturum cevabında
/// bulunmayan birim adı tutulur.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    required this._auth,
    required this._employees,
    required this._employeeId,
  });

  final AuthProvider _auth;
  final EmployeeRepository _employees;
  final int _employeeId;

  ViewStatus _status = ViewStatus.loading;
  String? _department;
  bool _disposed = false;

  /// Yalnızca birim satırının durumu; ekranın kalanı beklemez.
  ViewStatus get departmentStatus => _status;
  String? get department => _department;

  /// İlk yükleme ve "Tekrar dene".
  Future<void> loadDepartment() async {
    _status = ViewStatus.loading;
    _notify();
    await _fetchDepartment();
  }

  /// Aşağı çekerek yenileme (NFR-02). Hata döner, eski bilgiler kalır.
  Future<AppException?> refresh() async {
    final (userError, departmentError) = await (
      _refreshUser(),
      _fetchDepartment(),
    ).wait;
    return userError ?? departmentError;
  }

  Future<AppException?> _refreshUser() async {
    try {
      await _auth.refreshUser();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  Future<AppException?> _fetchDepartment() async {
    try {
      _department = (await _employees.fetchById(_employeeId)).departmentName;
      _status = ViewStatus.data;
      return null;
    } on AppException catch (e) {
      // Yenilemede önceki ad ekranda kalır.
      if (_department == null) _status = ViewStatus.error;
      return e;
    } finally {
      _notify();
    }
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
