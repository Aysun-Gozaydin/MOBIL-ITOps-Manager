import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/sample_assets.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_maintenance.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const searchPaths = [
  '/v1/assets',
  '/v1/tickets',
  '/v1/assignments',
  '/v1/maintenance',
];

/// Dört grup: 1 cihaz, 8 talep (ilk 5'i gelir), 3 zimmet, 7 bakım (ilk 5'i gelir).
Responses searchResponses() => {
  '/v1/assets': ok(pageJson([assetListItemJson()])),
  '/v1/tickets': ok(
    pageJson([
      for (var i = 0; i < 5; i++)
        ticketItemJson(
          id: 12 + i,
          title: 'Monitör sorunu ${i + 1}',
          priority: i == 0 ? 'HIGH' : 'MEDIUM',
          status: i < 3 ? 'OPEN' : 'CLOSED',
        ),
    ], total: 8),
  ),
  '/v1/assignments': ok(
    pageJson([
      assignmentJson(acknowledged: true),
      assignmentJson(id: 6, employeeName: 'Işıl İnce', returnType: 'RETURN'),
      assignmentJson(
        id: 4,
        employeeName: 'Kerem Erdoğan',
        returnType: 'RETURN',
      ),
    ], total: 3),
  ),
  '/v1/maintenance': ok(
    pageJson([
      maintenanceJson(overdue: true, scheduledDate: '2026-12-20'),
      for (var i = 0; i < 4; i++)
        maintenanceJson(id: 6 + i, status: 'COMPLETED'),
    ], total: 7),
  ),
};

/// Metni yazar ve arama gecikmesi kadar bekler.
Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}
