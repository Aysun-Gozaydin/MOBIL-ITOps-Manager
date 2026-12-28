import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/app_robot.dart';
import 'support/run_plan.dart';
import 'support/write_guard.dart';

// AC-15: docs/01-project-overview.md "Örnek senaryo", baştan sona tek akış.
// En fazla 1 talep ve 1 bakım açar; yalnızca tool/integration_test.sh ile başlatılır.

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AC-15: çalışan talep açar, BT bakımla çözer, çalışan bildirim alır, yönetici raporu görür',
    (tester) async {
      final plan = await RunPlan.load();
      if (plan.scenario != 'ac15') fail('Plan bu senaryo için değil: $plan');
      const maintenanceText = 'MOB-TEST AC-15: güç kablosu kontrolü';
      const resolution = 'MOB-TEST AC-15: güç kablosu yenilendi';
      final asset = plan.asset;

      final app = await AppRobot.launch(tester, plan, [
        WriteRule(
          'POST',
          '/v1/tickets',
          max: 1,
          allows: (body) =>
              body['title'] == plan.title && body['assetId'] == asset.id,
        ),
      ]);

      // 1. Çalışan kendi cihazıyla talep açar.
      await app.signIn(plan.employee);
      await app.openTab('Cihazlarım');
      await app.tap(find.textContaining('${asset.tag} · '));
      await app.waitFor(find.text('Zimmetli'));
      await app.tapButton('Sorun bildir');
      await app.waitForText('(${asset.tag})');
      await app.enter('Başlık *', plan.title);
      await app.enter('Açıklama', 'Bilgisayar açılmıyor. Deneme kaydıdır.');
      await app.closeKeyboard();
      await app.tapButton('Talebi gönder');
      final ticketId = await app.waitForNewRecord('/tickets');
      await app.waitFor(find.text('Açık'));
      await app.signOut();

      app.guard
        ..allow(
          WriteRule(
            'PATCH',
            '/v1/tickets/$ticketId',
            max: 1,
            allows: (body) => body['priority'] == 'HIGH' && body.length == 1,
          ),
        )
        ..allow(WriteRule('PATCH', '/v1/tickets/$ticketId/status', max: 3))
        ..allow(
          WriteRule(
            'POST',
            '/v1/maintenance',
            max: 1,
            allows: (body) =>
                body['assetId'] == asset.id &&
                body['ticketId'] == ticketId &&
                body['description'] == maintenanceText,
          ),
        );

      // 2. BT personeli talebi görür, önceliğini yükseltir, işleme alır.
      await app.signIn(plan.itStaff);
      await app.openTab('Talepler');
      await app.enterFirst(plan.title);
      await app.tap(find.textContaining('#$ticketId · '));
      await app.waitForLocation('/tickets/$ticketId');
      await app.tapButton('İşlemler');
      await app.tapInSheet('Önceliği değiştir');
      await app.tapInSheet('Yüksek');
      await app.waitFor(find.text('Yüksek'));
      await app.tapButton('İşleme al');
      await app.waitFor(find.widgetWithText(FilledButton, 'Çöz'));

      // 3. Düzeltici bakım açar; başlayınca cihaz "Bakımda" olur.
      await app.tapText('Bakım planla');
      await app.waitForText('(${asset.tag})');
      await app.tap(find.widgetWithText(ChoiceChip, 'Düzeltici bakım'));
      await app.tapText('Planlanan tarih *');
      await app.tapText('Tamam');
      await app.waitGone(find.byType(DatePickerDialog));
      await app.enter('Açıklama', maintenanceText);
      await app.closeKeyboard();
      await app.tapButton('Bakımı planla');
      final maintenanceId = await app.waitForNewRecord('/maintenance');
      app.guard.allow(
        WriteRule('PATCH', '/v1/maintenance/$maintenanceId/status', max: 2),
      );
      await app.tapButton('Başlat');
      await app.tapInDialog('Başlat');
      await app.waitFor(find.widgetWithText(FilledButton, 'Tamamla'));
      await app.goTo('/assets/${asset.id}');
      await app.waitFor(find.text('Bakımda'));

      // 4. Bakım tamamlanır, cihaz eski haline döner, talep açıklamayla çözülür.
      await app.goTo('/maintenance/$maintenanceId');
      await app.tapButton('Tamamla');
      await app.tapInDialog('Tamamla');
      await app.waitForText('Kapanan bakım kaydı değiştirilemez');
      await app.goTo('/assets/${asset.id}');
      await app.waitFor(find.text('Zimmetli'));
      await app.goTo('/tickets/$ticketId');
      await app.tapButton('Çöz');
      await app.enter('Çözüm açıklaması *', resolution);
      await app.tapButton('Talebi çöz');
      await app.waitFor(find.widgetWithText(FilledButton, 'Kapat'));
      await app.signOut();

      // 5. Çalışan bildirimden talebin çözüldüğünü görür.
      app.guard.allow(
        WriteRule('PATCH', r'/v1/notifications/\d+/read', max: 1),
      );
      await app.signIn(plan.employee);
      await app.openTab('Bildirimler');
      await app.waitForText('Talebiniz güncellendi: #$ticketId');
      await app.tap(find.textContaining('İşlemde → Çözüldü'));
      await app.waitForLocation('/tickets/$ticketId');
      await app.waitForText(resolution);
      expect(find.text('Çözüldü'), findsWidgets);
      await app.signOut();

      // 6. Yönetici rapordaki sayıları izler; sonra deneme talebini kapatır.
      await app.signIn(plan.admin);
      await app.openTab('Diğer');
      await app.tap(find.widgetWithText(ListTile, 'Raporlar'));
      await app.tap(find.widgetWithText(Tab, 'Talepler'));
      await app.waitForText('Toplam talep');
      await app.tap(find.widgetWithText(Tab, 'Bakım'));
      await app.waitForText('Açık bakımlar');
      await app.goTo('/tickets/$ticketId');
      await app.tapButton('Kapat');
      await app.enter('Kapanış açıklaması *', 'MOB-TEST AC-15 denemesi bitti');
      await app.tapButton('Talebi kapat');
      await app.waitForText('Kapalı talep değiştirilemez');
      await app.signOut();
    },
  );
}
