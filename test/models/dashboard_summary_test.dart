import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/dashboard_summary.dart';

import '../fakes/sample_summaries.dart';

void main() {
  test('T01 MySummary alanları doğru okunur (FR-10)', () {
    final summary = MySummary.fromJson(mySummaryJson());
    expect(
      [
        summary.assets,
        summary.pendingAcknowledgements,
        summary.openTickets,
        summary.totalTickets,
      ],
      [3, 2, 1, 5],
    );
  });

  test('T01 OrgSummary alanları doğru okunur (FR-11, FR-12)', () {
    final summary = OrgSummary.fromJson(orgSummaryJson());
    expect(
      [
        summary.totalAssets,
        summary.availableAssets,
        summary.assignedAssets,
        summary.maintenanceAssets,
        summary.faultyAssets,
        summary.activeAssignments,
        summary.pendingAcknowledgements,
        summary.openTickets,
        summary.urgentOpenTickets,
        summary.unassignedTickets,
        summary.overdueMaintenance,
        summary.upcomingMaintenance,
      ],
      [100, 31, 52, 11, 6, 53, 8, 24, 7, 5, 2, 14],
    );
  });

  test('T01 eksik alan 0 sayılmaz, hata olur (FR-10, FR-11)', () {
    for (final key in [
      'myAssets',
      'pendingAcknowledgements',
      'myOpenTickets',
      'myTotalTickets',
    ]) {
      final json = mySummaryJson()..remove(key);
      expect(() => MySummary.fromJson(json), throwsA(anything), reason: key);
    }
    for (final key in [
      'totalAssets',
      'availableAssets',
      'assignedAssets',
      'maintenanceAssets',
      'faultyAssets',
      'activeAssignments',
      'pendingAcknowledgements',
      'openTickets',
      'urgentOpenTickets',
      'unassignedTickets',
      'overdueMaintenance',
      'upcomingMaintenance',
    ]) {
      final json = orgSummaryJson()..remove(key);
      expect(() => OrgSummary.fromJson(json), throwsA(anything), reason: key);
    }
  });

  test('T06 MySummary boş: cihaz da talep de yok (NFR-01)', () {
    MySummary summary(int assets, int total) => MySummary.fromJson(
      mySummaryJson(assets: assets, pending: 0, open: 0, total: total),
    );
    expect(summary(0, 0).isEmpty, isTrue);
    expect(summary(1, 0).isEmpty, isFalse);
    expect(summary(0, 1).isEmpty, isFalse);
  });

  test('T06 OrgSummary boş: gösterilen bütün sayılar 0 (NFR-01)', () {
    final zeros = orgSummaryJson().map((key, _) => MapEntry(key, 0));
    expect(OrgSummary.fromJson(zeros).isEmpty, isTrue);
    expect(
      OrgSummary.fromJson({...zeros, 'upcomingMaintenance': 1}).isEmpty,
      isFalse,
    );
  });
}
