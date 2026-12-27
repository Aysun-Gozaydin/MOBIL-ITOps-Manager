import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/assignment.dart';
import '../repositories/assignment_repository.dart';

/// Cihazı bugüne kadar kullananlar (FR-23). Ayrı istektir: hatası zimmet detayını etkilemez.
class AssignmentHistoryProvider extends ChangeNotifier {
  AssignmentHistoryProvider({
    required AssignmentRepository repository,
    required this.assetId,
  }) : _repo = repository {
    _repo.changes.addListener(refresh);
  }

  final AssignmentRepository _repo;
  final int assetId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  List<Assignment> _items = const [];

  ViewStatus get status => _status;
  AppException? get error => _error;
  List<Assignment> get items => _items;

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

  /// Hata olursa eski geçmiş ekranda kalır.
  Future<void> refresh() async {
    try {
      await _fetch();
      _notify();
    } on AppException {
      // Aşağı çekmenin hatasını detay isteği gösterir.
    }
  }

  Future<void> _fetch() async {
    _items = await _repo.fetchAssetHistory(assetId);
    _status = _items.isEmpty ? ViewStatus.empty : ViewStatus.data;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repo.changes.removeListener(refresh);
    super.dispose();
  }
}
