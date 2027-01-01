import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:itops_mobile/models/audit_entry.dart';
import 'package:itops_mobile/repositories/audit_repository.dart';

import 'support/app_robot.dart';
import 'support/run_plan.dart';
import 'support/write_rules.dart';

// Üç rolün uçtan uca akışı (docs/prompts/release/final-release.md bölüm 7, I1 - I5).
// Gerçek sunucuyla çalışır; yalnızca tool/integration_test.sh ile başlatılır.

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late final RunPlan plan;
  setUpAll(() async {
    plan = await RunPlan.load();
    if (plan.scenario != 'roles' && !plan.isReadOnly) {
      fail('Plan bu senaryo için değil: $plan');
    }
  });

  testWidgets(
    'I1, I4, I5: EMPLOYEE yalnızca kendi kayıtlarını görür (R09, R13, R15, FR-09)',
    (tester) async {
      final app = await AppRobot.launch(tester, plan, const []);
      await app.signIn(plan.employee);

      await app.openTab('Diğer');
      await app.waitForText('Zimmetlerim');
      for (final hidden in [
        'Bakımlar',
        'Raporlar',
        'Kullanıcılar',
        'Kategoriler',
        'Departmanlar',
        'Denetim kaydı',
      ]) {
        expect(find.text(hidden), findsNothing);
      }

      await app.openTab('Cihazlarım');
      await app.tap(find.textContaining('Zimmetli'));
      await app.waitForLocation(RegExp(r'/assets/\d+'));
      expect(find.text('İade al'), findsNothing);
      await app.tapButton('Sorun bildir');
      await app.tapButton('Talebi gönder');
      await app.waitForText('Başlık zorunludur');

      await _expectHomeInsteadOf(app, [
        '/search',
        '/maintenance',
        '/maintenance/new',
        '/reports',
        '/users',
        '/users/1',
        '/users/new',
        '/categories',
        '/departments',
        '/audit-logs',
        '/assets/new',
        '/assignments/new',
      ]);

      for (final path in [
        '/v1/assets',
        '/v1/assignments',
        '/v1/maintenance',
        '/v1/users',
        '/v1/employees',
        '/v1/audit-logs',
        '/v1/reports/overview',
        '/v1/reports/costs',
        '/v1/tickets/workload',
        // AC-07: başkasının talebi.
        '/v1/tickets/${plan.foreignTicketId!}',
      ]) {
        await app.expectForbidden('GET', path);
      }
      for (final (method, path) in [
        if (!plan.isReadOnly) ...[
          ('POST', '/v1/assets'),
          ('PATCH', '/v1/assets/0/status'),
          ('POST', '/v1/assignments'),
          ('POST', '/v1/assignments/0/return'),
          ('POST', '/v1/maintenance'),
          ('PATCH', '/v1/maintenance/0/status'),
          ('PATCH', '/v1/tickets/0/status'),
          ('POST', '/v1/asset-categories'),
          ('POST', '/v1/departments'),
          ('POST', '/v1/users'),
          ('PATCH', '/v1/users/0/role'),
        ],
      ]) {
        await app.expectForbidden(method, path);
      }
      await app.signOut();
    },
  );

  testWidgets(
    'I2, I4, I5: IT_STAFF cihazı bulur, durumunu değiştirir; yönetici işlerini yapamaz (R09, R13, R15, FR-19, FR-71)',
    (tester) async {
      final app = await AppRobot.launch(
        tester,
        plan,
        plan.isReadOnly ? const [] : assetStatusRules(plan.asset.id),
      );
      await app.signIn(plan.itStaff);

      await app.tapText('Cihaz, talep, etiket ara…');
      await app.waitForPage('Arama');
      await app.enterFirst(plan.asset.tag);
      await app.tap(find.textContaining('${plan.asset.tag} · '));
      await app.waitForLocation('/assets/${plan.asset.id}');
      await app.waitFor(find.text('Müsait'));

      if (!plan.isReadOnly) {
        await app.tapButton('İşlemler');
        await app.tapInSheet('Durumu değiştir');
        await app.tapInSheet('Arızalı');
        await app.waitGone(find.byType(BottomSheet));
        await app.tapButton('Durumu değiştir');
        await app.tapInSheet('Müsait');
        await app.waitGone(find.byType(BottomSheet));
      }
      await app.waitFor(find.widgetWithText(FilledButton, 'Zimmetle'));

      await _expectHomeInsteadOf(app, [
        '/audit-logs',
        '/departments',
        '/departments/new',
        '/users/new',
      ]);
      for (final path in ['/v1/audit-logs', '/v1/reports/costs']) {
        await app.expectForbidden('GET', path);
      }
      for (final (method, path) in [
        if (!plan.isReadOnly) ...[
          ('POST', '/v1/users'),
          ('PATCH', '/v1/users/0/role'),
          ('PATCH', '/v1/users/0/status'),
          ('POST', '/v1/departments'),
          ('PUT', '/v1/departments/0'),
          ('POST', '/v1/assets/0/locations'),
        ],
      ]) {
        await app.expectForbidden(method, path);
      }
      await app.signOut();
    },
  );

  testWidgets(
    'I3: ADMIN kullanıcıları, denetim kaydını ve maliyeti görür (R09, FR-47, FR-48, FR-60)',
    (tester) async {
      final app = await AppRobot.launch(tester, plan, const []);
      await app.signIn(plan.admin);

      await app.openTab('Diğer');
      await app.tap(find.widgetWithText(ListTile, 'Kullanıcılar'));
      await app.waitFor(find.textContaining(RegExp(r'^\d+ kullanıcı')));

      if (!plan.isReadOnly) {
        // I2'nin iki satırı: Müsait → Arızalı → Müsait.
        final changes = (await AuditRepository(app.api).fetchPage(
          action: AuditAction.statusChange,
          entityType: 'assets',
        )).content.where((e) => e.entityId == plan.asset.id).take(2).toList();
        expect(changes.map((e) => e.newValues?['status']), [
          'AVAILABLE',
          'FAULTY',
        ]);
        await app.goTo('/more');
        await app.tap(find.widgetWithText(ListTile, 'Denetim kaydı'));
        for (final entry in changes) {
          await app.scrollTo(find.byKey(ValueKey(entry.id)));
        }
      }

      await app.goTo('/more');
      await app.tap(find.widgetWithText(ListTile, 'Raporlar'));
      await app.waitForText('Kategoriye göre cihaz');
      await app.tap(find.widgetWithText(Tab, 'Maliyet'));
      await app.waitForText('Satın alma değeri');
      await app.signOut();
    },
  );
}

Future<void> _expectHomeInsteadOf(AppRobot app, List<String> locations) async {
  for (final location in locations) {
    // Ana sayfadan farklı bir yerden gidilir; yoksa hiç yönlenmemek de geçer sayılırdı.
    await app.goTo('/help');
    await app.waitForLocation('/help');
    await app.goTo(location);
    await app.waitForLocation('/home');
  }
}
