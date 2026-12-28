import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_timeline.dart';
import 'package:itops_mobile/widgets/info_row.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_maintenance.dart';
import '../../fakes/sample_notifications.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _list = '/v1/maintenance';
const _one = '/v1/maintenance/5';
const _status = '/v1/maintenance/5/status';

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

  Finder primary(String label) => find.widgetWithText(FilledButton, label);

  Future<AppHarness> openWith(
    WidgetTester tester,
    Map<String, dynamic> maintenance, {
    String role = 'IT_STAFF',
    Map<String, dynamic>? after,
  }) => openAt(
    tester,
    role,
    '/maintenance/5',
    responses: {
      _one: ok(maintenanceDetailJson(maintenance)),
      _status: ok(maintenanceDetailJson(after ?? maintenance)),
    },
  );

  List<Object?> statusRequests(AppHarness app) => [
    for (final r in app.sent)
      if (r.method == 'PATCH') r.data,
  ];

  for (final (status, primaryLabel, others) in const [
    ('PLANNED', 'Başlat', ['Düzenle', 'İptal et']),
    ('IN_PROGRESS', 'Tamamla', ['Beklemeye al', 'Düzenle', 'İptal et']),
    ('WAITING', 'Devam et', ['Tamamla', 'Düzenle', 'İptal et']),
  ]) {
    testWidgets('T08 $status işlemleri (FR-39, FR-40)', (tester) async {
      await openWith(tester, maintenanceJson(status: status));
      expect(primary(primaryLabel), findsOneWidget);
      await tap(tester, find.text('İşlemler'));
      expect([
        for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
          (tile.title! as Text).data,
      ], others);
    });
  }

  for (final status in ['COMPLETED', 'CANCELLED']) {
    testWidgets('T08 $status: işlem yok, nedeni yazar (FR-40)', (tester) async {
      await openWith(tester, maintenanceJson(status: status), role: 'ADMIN');
      expect(find.text('Kapanan bakım kaydı değiştirilemez'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('İşlemler'), findsNothing);
    });
  }

  testWidgets('T09 başlatma onayla; "Vazgeç" istek göndermez; çift dokunma '
      'tek istek (FR-39, NFR-08)', (tester) async {
    final app = await openWith(
      tester,
      maintenanceJson(),
      after: maintenanceJson(status: 'IN_PROGRESS'),
    );
    await tap(tester, primary('Başlat'));
    expect(
      find.text(
        'A-0001 cihazı "Bakımda" olur. Cihaz birine zimmetliyse zimmet sürer.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Vazgeç'));
    expect(statusRequests(app), isEmpty);

    final answer = Completer<ResponseBody>();
    app.responses[_status] = () => answer.future;
    await tap(tester, primary('Başlat'));
    await tester.tap(primary('Başlat').last);
    // Pencere kapanır, sonraki karede ağaçtan kalkar.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<FilledButton>(primary('Başlat')).onPressed, isNull);
    answer.complete(
      await ok(maintenanceDetailJson(maintenanceJson(status: 'IN_PROGRESS')))(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bakım başlatıldı'), findsOneWidget);
    expect(primary('Tamamla'), findsOneWidget);
    expect(statusRequests(app), [
      {'status': 'IN_PROGRESS'},
    ]);
    // Güncel kayıt cevapta geldi; detay ayrıca istenmez.
    expect(app.requestCount(_one), 1);
  });

  testWidgets('T09 beklemeye alma ve devam onay istemez (FR-39)', (
    tester,
  ) async {
    final app = await openWith(
      tester,
      maintenanceJson(status: 'IN_PROGRESS'),
      after: maintenanceJson(status: 'WAITING'),
    );
    await tap(tester, find.text('İşlemler'));
    await tap(tester, find.text('Beklemeye al'));
    expect(find.text('Bakım beklemeye alındı'), findsOneWidget);
    app.responses[_status] = ok(
      maintenanceDetailJson(maintenanceJson(status: 'IN_PROGRESS')),
    );
    await tap(tester, primary('Devam et'));
    expect(find.text('Bakıma devam ediliyor'), findsOneWidget);
    expect(statusRequests(app), [
      {'status': 'WAITING'},
      {'status': 'IN_PROGRESS'},
    ]);
  });

  testWidgets('T09 tamamlama: maliyet yoksa uyarır, "Önce bilgileri gir" '
      'formu açar (FR-40)', (tester) async {
    final app = await openWith(
      tester,
      maintenanceJson(status: 'IN_PROGRESS'),
      after: maintenanceJson(status: 'COMPLETED'),
    );
    await tap(tester, primary('Tamamla'));
    expect(
      find.textContaining('Maliyet girilmedi, sonradan eklenemez.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Önce bilgileri gir'));
    expect(title('Bakımı düzenle'), findsOneWidget);
    expect(statusRequests(app), isEmpty);
    await tap(tester, find.byTooltip('Geri'));

    await tap(tester, primary('Tamamla'));
    await tap(tester, primary('Tamamla').last);
    expect(find.text('Bakım tamamlandı'), findsOneWidget);
    expect(find.text('Kapanan bakım kaydı değiştirilemez'), findsOneWidget);
    expect(statusRequests(app), [
      {'status': 'COMPLETED'},
    ]);
  });

  testWidgets('T09 tamamlama onayı girilmiş maliyeti ve parçayı gösterir '
      '(FR-40)', (tester) async {
    await openWith(tester, fullMaintenanceJson());
    await tap(tester, primary('Tamamla'));
    expect(
      find.text(
        'Maliyet: 1.850,50 ₺ (garanti kapsamında)\n\n'
        'Değişen parça: Fan\n\n'
        'Tamamlanan kayıt değiştirilemez.',
      ),
      findsOneWidget,
    );
  });

  for (final (status, warns) in const [
    ('PLANNED', false),
    ('IN_PROGRESS', true),
    ('WAITING', true),
  ]) {
    testWidgets('T09 $status iptali: cihaz uyarısı ${warns ? 'var' : 'yok'} '
        '(FR-39)', (tester) async {
      final app = await openWith(
        tester,
        maintenanceJson(status: status),
        after: maintenanceJson(status: 'CANCELLED'),
      );
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('İptal et'));
      expect(
        find.textContaining('durumunu cihaz detayından "Arızalı" yapın'),
        warns ? findsOneWidget : findsNothing,
      );
      await tap(tester, primary('İptal et'));
      expect(find.text('Bakım iptal edildi'), findsOneWidget);
      expect(statusRequests(app), [
        {'status': 'CANCELLED'},
      ]);
    });
  }

  for (final message in [
    'Bu cihazda zaten açık (devam eden/bekleyen) bir bakım var',
    'Bu bakım durum geçişine izin verilmiyor',
  ]) {
    testWidgets('T09 409 "$message": pencere, sonra yenileme (FR-39)', (
      tester,
    ) async {
      final app = await openWith(tester, maintenanceJson());
      app.responses[_status] = failure(409, message);
      await tap(tester, primary('Başlat'));
      await tap(tester, primary('Başlat').last);
      expect(find.text(message), findsOneWidget);
      await tap(tester, find.text('Kapat'));
      expect(find.text('Planlandı'), findsWidgets);
      expect(app.requestCount(_one), 2);
    });
  }

  testWidgets('T09 ağ hatasında kayıt değişmez, mesaj çıkar (NFR-01)', (
    tester,
  ) async {
    final app = await openWith(tester, maintenanceJson());
    app.responses[_status] = networkError;
    await tap(tester, primary('Başlat'));
    await tap(tester, primary('Başlat').last);
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(primary('Başlat'), findsOneWidget);
  });

  for (final size in checkedSizes) {
    testWidgets('T13 detay ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await openAt(
        tester,
        'ADMIN',
        '/maintenance/5',
        size: size,
        textScale: 1.3,
        responses: {_one: ok(maintenanceDetailJson(fullMaintenanceJson()))},
      );
      expect(tester.takeException(), isNull);
      await tap(tester, primary('Tamamla'));
      expect(tester.takeException(), isNull);
    });
  }
}
