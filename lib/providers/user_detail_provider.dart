import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/employee.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../repositories/employee_repository.dart';
import '../repositories/user_repository.dart';

/// Kullanıcı detayının durumu (FR-48) ve hesap işlemleri (FR-49, FR-50, FR-51). Ekranda her zaman
/// sunucunun döndürdüğü kayıt gösterilir.
class UserDetailProvider extends ChangeNotifier {
  UserDetailProvider({
    required this._users,
    required this._employees,
    required this.userId,
  }) {
    _users.changes.addListener(_onChanged);
  }

  final UserRepository _users;
  final EmployeeRepository _employees;
  final int userId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  User? _user;
  EmployeeOption? _employee;
  bool _isChanging = false;

  ViewStatus get status => _status;
  AppException? get error => _error;
  User? get user => _user;

  /// Birim ve çalışanın aktifliği kullanıcı cevabında yoktur. Alınamadıysa null; sayfa yine açılır.
  EmployeeOption? get employee => _employee;

  /// Bilinmiyorsa aktif sayılır, son kararı backend verir.
  bool get isEmployeeActive => _employee?.isActive ?? true;

  /// İstek sürüyor: düğmeler kilitlidir, ikinci istek gitmez.
  bool get isChanging => _isChanging;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      await _fetch();
      _status = ViewStatus.data;
    } on AppException catch (e) {
      _status = ViewStatus.error;
      _error = e;
    }
    _notify();
  }

  /// Aşağı çekerek yenileme. Hata olursa eski bilgi kalır ve hata döner.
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
    final user = await _users.fetchUser(userId);
    try {
      _employee = await _employees.fetchById(user.employeeId);
    } on AppException {
      // Önceki bilgi varsa kalır.
    }
    _user = user;
  }

  Future<AppException?> changeStatus(AccountStatus status) =>
      _change(() => _users.changeStatus(userId, status));

  Future<AppException?> changeRole(UserRole role) =>
      _change(() => _users.changeRole(userId, role));

  /// Başarılıysa null, değilse hata döner.
  Future<AppException?> _change(Future<User> Function() request) async {
    if (_isChanging) return null;
    _isChanging = true;
    _notify();
    try {
      _user = await request();
      return null;
    } on AppException catch (e) {
      return e;
    } finally {
      _isChanging = false;
      _notify();
    }
  }

  /// Bu ekranın kendi işleminde güncel kayıt zaten cevapta gelir.
  void _onChanged() {
    if (!_isChanging) refresh();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _users.changes.removeListener(_onChanged);
    super.dispose();
  }
}
