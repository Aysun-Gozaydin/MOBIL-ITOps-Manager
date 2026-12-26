import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/ticket.dart';

import '../fakes/sample_tickets.dart';

void main() {
  test('T01 detayın bütün alanları okunur (FR-31)', () {
    final detail = TicketDetail.fromJson(
      ticketDetailJson(
        ticket: ticketItemJson(
          status: 'RESOLVED',
          priority: 'CRITICAL',
          category: 'NETWORK',
          assigneeId: 32,
          assigneeName: 'Deniz Kurt',
        ),
        resolutionNote: 'Kablo değişti',
        resolutionMinutes: 1800,
        comments: [commentJson(role: null)],
        history: [
          historyJson(null, 'OPEN'),
          historyJson('OPEN', 'IN_PROGRESS', by: 'Deniz Kurt'),
        ],
      ),
    );
    final ticket = detail.ticket;
    expect(
      (ticket.id, ticket.type, ticket.category, ticket.priority, ticket.status),
      (
        12,
        TicketType.incident,
        TicketCategory.network,
        TicketPriority.critical,
        TicketStatus.resolved,
      ),
    );
    expect((ticket.requesterId, ticket.assigneeId, ticket.assetId), (7, 32, 1));
    expect(ticket.resolvedAt, DateTime.utc(2026, 12, 26, 13));
    expect(
      (detail.resolutionNote, detail.resolutionMinutes),
      ('Kablo değişti', 1800),
    );
    expect(detail.comments.single.authorRole, isNull);
    expect(detail.history.map((h) => h.title), [
      'Talep açıldı',
      'Açık → İşlemde',
    ]);
  });

  test('T01 boş olabilen alanlar boş gelir (FR-31)', () {
    final json = ticketItemJson()
      ..['assetId'] = null
      ..['assetTag'] = null;
    final ticket = TicketItem.fromJson(json);
    expect([
      ticket.assigneeId,
      ticket.assigneeName,
      ticket.assetId,
      ticket.assetTag,
    ], everyElement(isNull));
    expect(ticket.resolvedAt, isNull);
  });

  test('T01 eksik zorunlu alan ve bilinmeyen değer hatadır', () {
    for (final key in ['ticketId', 'title', 'requesterName', 'createdAt']) {
      final json = ticketItemJson()..remove(key);
      expect(() => TicketItem.fromJson(json), throwsA(anything), reason: key);
    }
    for (final key in ['status', 'priority', 'category', 'ticketType']) {
      final json = ticketItemJson()..[key] = 'YOK';
      expect(() => TicketItem.fromJson(json), throwsFormatException);
    }
  });

  test('T06 süre metinleri (FR-28, FR-31)', () {
    String age(int hours, [String status = 'OPEN']) =>
        TicketItem.fromJson(ticketItemJson(ageHours: hours, status: status))
            .ageText;
    expect(
      [age(0), age(1), age(23), age(24), age(71)],
      [
        'Az önce açıldı',
        '1 saattir açık',
        '23 saattir açık',
        '1 gündür açık',
        '2 gündür açık',
      ],
    );
    expect(
      [age(0, 'RESOLVED'), age(5, 'RESOLVED'), age(48, 'CLOSED')],
      [
        '1 saatten kısa sürede çözüldü',
        '5 saatte çözüldü',
        '2 günde sonuçlandı',
      ],
    );
    expect([0, 45, 60, 185, 1440, 3065].map(formatMinutes), [
      '1 dakikadan az',
      '45 dakika',
      '1 saat',
      '3 saat 5 dakika',
      '1 gün',
      '2 gün 3 saat',
    ]);
  });
}
