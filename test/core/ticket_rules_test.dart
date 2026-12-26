import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/ticket.dart';

import '../fakes/sample_tickets.dart';
import '../fakes/sample_user.dart';

void main() {
  test('T03 durum geçişleri: 5 durum × 3 rol (FR-36, AC-10)', () {
    // docs/modules/tickets.md iş kuralı 1'den elle yazıldı.
    const expected = {
      TicketStatus.open: {TicketStatus.inProgress, TicketStatus.closed},
      TicketStatus.inProgress: {
        TicketStatus.waiting,
        TicketStatus.resolved,
        TicketStatus.closed,
      },
      TicketStatus.waiting: {TicketStatus.inProgress, TicketStatus.closed},
      TicketStatus.resolved: {TicketStatus.closed},
      TicketStatus.closed: <TicketStatus>{},
    };
    expected.forEach((from, to) {
      for (final role in [UserRole.admin, UserRole.itStaff]) {
        expect(nextTicketStatuses(role, from).toSet(), to, reason: '$from');
      }
      expect(nextTicketStatuses(UserRole.employee, from), isEmpty);
    });
  });

  test('T03 yalnızca BT personeline atanır (FR-35)', () {
    expect(UserRole.values.where(canBeAssignedTickets), [UserRole.itStaff]);
  });

  test('T03 yorumu yazan veya ADMIN siler, kapalı talepte kimse (FR-33, '
      'AC-11)', () {
    // Örnek kullanıcının kullanıcı numarası 12, çalışan numarası 34'tür.
    TicketComment by(int authorId) =>
        TicketComment.fromJson(commentJson(authorId: authorId));
    bool allowed(String role, int authorId, [String status = 'RESOLVED']) =>
        canDeleteComment(
          sampleUser(role: role),
          by(authorId),
          enumFromApi(TicketStatus.values, status),
        );
    for (final role in ['EMPLOYEE', 'IT_STAFF']) {
      expect(allowed(role, 34), isTrue, reason: role);
      expect(allowed(role, 7), isFalse, reason: role);
      // Kullanıcı numarasıyla karşılaştırılsaydı burada izin çıkardı.
      expect(allowed(role, 12), isFalse, reason: role);
    }
    expect(allowed('ADMIN', 7), isTrue);
    for (final role in ['EMPLOYEE', 'IT_STAFF', 'ADMIN']) {
      expect(allowed(role, 34, 'CLOSED'), isFalse, reason: role);
    }
  });

  test('T03 kapanış notu sınırı birleşimi 1000 karaktere sığdırır (FR-36, '
      'R27)', () {
    expect(closingNoteLimit(null), 900);
    for (final (length, limit) in [
      (1, 900),
      (82, 900),
      (83, 900),
      (84, 899),
      (900, 83),
      (1000, 0),
    ]) {
      final note = 'x' * length;
      expect(closingNoteLimit(note), limit, reason: '$length');
      if (limit > 0) {
        // Backend'in birleştirmesi (TicketService.changeStatus).
        final joined = '$note\n— Kapanış notu: ${'y' * limit}';
        expect(joined.length, lessThanOrEqualTo(1000));
      }
    }
  });

  test('T05 alt rotaların yetkisi (R13)', () {
    expect(actionForPath('/tickets/new'), AppAction.ticketCreate);
    expect(actionForPath('/tickets/5'), AppAction.ticketView);
    expect(actionForPath('/tickets'), isNull);
  });
}
