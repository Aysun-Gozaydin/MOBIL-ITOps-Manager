import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/info_row.dart';

import '../../fakes/sample_assets.dart';
import '../../fakes/sample_maintenance.dart';
import '../../fakes/sample_notifications.dart';
import '../assets/asset_test_helpers.dart';

const _list = '/v1/maintenance';
const _one = '/v1/maintenance/5';

/// Bütün alanları dolu, süren bakım.
Map<String, dynamic> fullMaintenanceJson({String status = 'IN_PROGRESS'}) =>
    maintenanceJson(
      type: 'CORRECTIVE',
      status: status,
      startedDate: '2026-12-26',
      completedDate: status == 'COMPLETED' ? '2026-12-27' : null,
      cost: 1850.5,
      coveredByWarranty: true,
      serviceProvider: 'Anadolu Bilişim',
      partsReplaced: 'Fan',
      ticketId: 12,
      faultId: 8,
    );

void main() {
  Map<String, String> rows(WidgetTester tester) => {
    for (final row in tester.widgetList<InfoRow>(find.byType(InfoRow)))
      row.label: row.value,
  };

  testWidgets('T08 bölümler, bağlantılar ve geçmiş (FR-37, FR-40)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'IT_STAFF',
      '/maintenance/5',
      size: const Size(400, 1600),
      responses: {
        _one: ok(
          maintenanceDetailJson(fullMaintenanceJson(status: 'COMPLETED'), [
            maintenanceEventJson('PLANNED'),
            maintenanceEventJson('IN_PROGRESS', id: 2, oldStatus: 'PLANNED'),
            maintenanceEventJson('COMPLETED', id: 3, oldStatus: 'IN_PROGRESS'),
          ]),
        ),
      },
    );
    expect(title('Bakım #5'), findsOneWidget);
    expect(find.text('A-0001 · Düzeltici bakım'), findsOneWidget);
    expect(rows(tester), {
      'Planlanan': '30.12.2026',
      'Başlangıç': '26.12.2026',
      'Bitiş': '27.12.2026',
      'Sorumlu': 'Mehmet Kaya',
      'Açıklama': 'Toz temizliği',
      'Değişen parça': 'Fan',
      'Servis sağlayıcı': 'Anadolu Bilişim',
      'Maliyet': '1.850,50 ₺',
      'Garanti kapsamında': 'Evet',
      'Cihaz': 'Dell Latitude 5440 (A-0001)',
      'Arıza kaydı': '#8',
    });
    // En yeni üstte.
    expect(
      [
        for (final e
            in tester.widget<AppTimeline>(find.byType(AppTimeline)).entries)
          e.title,
      ],
      ['Tamamlandı', 'Devam ediyor', 'Planlandı'],
    );
    await tap(tester, find.text('Talep #12'));
    expect(title('Talep #12'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    await tap(tester, find.text('Cihazı aç'));
    expect(app.requests, contains('/v1/assets/1'));
  });

  testWidgets('T08 boş alanlar "Girilmedi"; talep yoksa bağlantısı da yok '
      '(FR-37)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/maintenance/5',
      responses: {
        _one: ok(
          maintenanceDetailJson(
            maintenanceJson(
              overdue: true,
              description: null,
              assignedToId: null,
              assigneeName: null,
            ),
          ),
        ),
      },
    );
    expect(find.text('Gecikti'), findsOneWidget);
    expect(rows(tester), {
      'Planlanan': '30.12.2026',
      'Sorumlu': 'Atanmamış',
      'Açıklama': 'Girilmedi',
      'Değişen parça': 'Girilmedi',
      'Servis sağlayıcı': 'Girilmedi',
      'Maliyet': 'Girilmedi',
      'Garanti kapsamında': 'Hayır',
      'Cihaz': 'Dell Latitude 5440 (A-0001)',
    });
    expect(find.textContaining('Talep #'), findsNothing);
  });

  testWidgets('T08 listeden açılır ve geri dönülür; olmayan kayıtta "Geri '
      'dön" (FR-37, NFR-01)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/maintenance');
    await tap(tester, find.text('Dell Latitude 5440'));
    expect(title('Bakım #5'), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));
    app.responses[_one] = failure(404, 'Bakım kaydı bulunamadı: 5');
    await tap(tester, find.text('Dell Latitude 5440'));
    expect(find.text(AppErrorMessages.notFound), findsOneWidget);
    await tap(tester, find.text('Geri dön'));
    expect(title('Bakımlar'), findsOneWidget);
    expect(app.requestCount(_list), 1);
  });

  testWidgets('T05 bakım bildirimi bakım detayını açar (FR-45)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/notifications',
      responses: {
        '/v1/notifications': ok(
          pageJson([
            notificationJson(
              id: 4,
              type: 'MAINTENANCE_OVERDUE',
              title: 'Bakım gecikti: A-0001',
              ticketId: null,
              assetId: 1,
              maintenanceId: 5,
            ),
          ]),
        ),
        '/v1/notifications/4/read': ok({'unread': 0}),
      },
    );
    await tap(tester, find.textContaining('Bakım gecikti'));
    expect(title('Bakım #5'), findsOneWidget);
  });
}
