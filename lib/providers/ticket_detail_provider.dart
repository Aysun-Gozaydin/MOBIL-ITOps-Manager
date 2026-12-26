import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../core/view_status.dart';
import '../models/ticket.dart';
import '../repositories/ticket_repository.dart';

/// Talep detayının durumu (FR-31). Bütün işlemler sunucunun döndürdüğü güncel talebi gösterir,
/// ekranda tahmini değer tutulmaz (iş kuralı 12).
class TicketDetailProvider extends ChangeNotifier {
  TicketDetailProvider({
    required TicketRepository repository,
    required this.ticketId,
  }) : _repo = repository;

  final TicketRepository _repo;
  final int ticketId;
  bool _disposed = false;

  ViewStatus _status = ViewStatus.loading;
  AppException? _error;
  TicketDetail? _detail;
  bool _isChanging = false;

  ViewStatus get status => _status;
  AppException? get error => _error;
  TicketDetail? get detail => _detail;

  /// Bir istek sürüyor: düğmeler kilitlidir, ikinci istek gitmez.
  bool get isChanging => _isChanging;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _error = null;
    _notify();
    try {
      _detail = await _repo.fetchTicket(ticketId);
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
      _detail = await _repo.fetchTicket(ticketId);
      _notify();
      return null;
    } on AppException catch (e) {
      return e;
    }
  }

  Future<AppException?> addComment(String body) =>
      change((repo) => repo.addComment(ticketId, body));

  /// Silme cevabı boştur; talep yeniden istenir (FR-33).
  Future<AppException?> deleteComment(int commentId) => change((repo) async {
    await repo.deleteComment(ticketId, commentId);
    return repo.fetchTicket(ticketId);
  });

  /// [action]'ı çalıştırır; başarılıysa null, değilse hata döner.
  Future<AppException?> change(
    Future<TicketDetail> Function(TicketRepository repo) action,
  ) async {
    if (_isChanging) return null;
    _isChanging = true;
    _notify();
    try {
      _detail = await action(_repo);
      return null;
    } on AppException catch (e) {
      return e;
    } finally {
      _isChanging = false;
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
