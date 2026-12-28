import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/page_result.dart';
import '../models/ticket.dart';
import '../services/api_client.dart';
import 'response_parser.dart';

/// Destek talebi uçları (`/api/v1/tickets`). Talep silinmez, kapatılır; yalnızca yorum silinir.
class TicketRepository {
  TicketRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  final _changes = ValueNotifier<int>(0);

  /// Talep eklenince veya değişince haber verir; açık olan liste kendini yeniler (iş kuralı 12).
  Listenable get changes => _changes;

  /// Backend EMPLOYEE'ye yalnızca kendi taleplerini döner (FR-28, FR-29). Boş filtre gönderilmez.
  /// [open]: çözülmemişler (açık, işlemde, beklemede).
  Future<PageResult<TicketItem>> fetchTickets({
    int page = 0,
    int size = pageSize,
    String query = '',
    bool open = false,
    TicketStatus? status,
    TicketPriority? priority,
    bool mine = false,
    bool unassigned = false,
  }) async {
    final q = query.trim();
    final data = await _api.get(
      '/v1/tickets',
      query: {
        'page': page,
        'size': size,
        if (q.isNotEmpty) 'q': q,
        if (open) 'open': true,
        'status': ?status?.apiValue,
        'priority': ?priority?.apiValue,
        if (mine) 'mine': true,
        if (unassigned) 'unassigned': true,
      },
    );
    return parseObject(
      data,
      (json) => PageResult.fromJson(json, TicketItem.fromJson),
    );
  }

  /// Talep detayı; EMPLOYEE başkasının talebinde 403 alır (FR-31).
  Future<TicketDetail> fetchTicket(int id) async =>
      _detail(await _api.get('/v1/tickets/$id'));

  Future<TicketDetail> createTicket(TicketInput input) async =>
      _changed(await _api.post('/v1/tickets', data: input.toJson()));

  /// Yalnızca verilen alan değişir (FR-34).
  Future<TicketDetail> classify(
    int id, {
    TicketPriority? priority,
    TicketCategory? category,
    TicketType? type,
  }) async => _changed(
    await _api.patch(
      '/v1/tickets/$id',
      data: {
        'priority': ?priority?.apiValue,
        'category': ?category?.apiValue,
        'ticketType': ?type?.apiValue,
      },
    ),
  );

  /// [employeeId] null ise atama kaldırılır; yalnızca açık talepte olur (FR-35).
  Future<TicketDetail> assign(int id, int? employeeId) async => _changed(
    await _api.patch(
      '/v1/tickets/$id/assign',
      data: {'assigneeId': employeeId},
    ),
  );

  /// Çözerken ve kapatırken [note] zorunludur (FR-36).
  Future<TicketDetail> changeStatus(
    int id,
    TicketStatus status, {
    String? note,
  }) async => _changed(
    await _api.patch(
      '/v1/tickets/$id/status',
      data: {'status': status.apiValue, 'note': ?note?.trim()},
    ),
  );

  Future<List<StaffWorkload>> fetchWorkload() async =>
      parseList(await _api.get('/v1/tickets/workload'), StaffWorkload.fromJson);

  /// Yorum listeyi değiştirmez, [changes] haber vermez.
  Future<TicketDetail> addComment(int id, String body) async => _detail(
    await _api.post('/v1/tickets/$id/comments', data: {'body': body.trim()}),
  );

  /// Cevabı boştur (204); detay yeniden istenir (FR-33).
  Future<void> deleteComment(int id, int commentId) =>
      _api.delete('/v1/tickets/$id/comments/$commentId');

  TicketDetail _changed(Object? data) {
    // Cevap okunamasa bile kayıt değişmiştir.
    _changes.value++;
    return _detail(data);
  }

  static TicketDetail _detail(Object? data) =>
      parseObject(data, TicketDetail.fromJson);
}
