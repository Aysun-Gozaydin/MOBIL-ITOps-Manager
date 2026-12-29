import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/app_notification.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/assignment.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/maintenance.dart';
import 'package:itops_mobile/models/ticket.dart';
import 'package:itops_mobile/services/list_cache.dart';

import '../fakes/memory_list_storage.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_maintenance.dart';
import '../fakes/sample_notifications.dart';
import '../fakes/sample_tickets.dart';

final _time = DateTime.utc(2026, 12, 25, 11, 30);

void main() {
  late MemoryListStorage storage;
  late ListCache cache;

  setUp(() {
    storage = MemoryListStorage();
    cache = ListCache(storage);
  });

  ListCopy<AssetListItem> assets([ListCache? of]) =>
      (of ?? cache).copyOf<AssetListItem>(
        'assets',
        toJson: (item) => item.toCacheJson(),
        fromJson: AssetListItem.fromJson,
      );

  SavedList<AssetListItem> list(int count, {int? total}) => (
    items: [
      for (var id = 1; id <= count; id++)
        AssetListItem.fromJson(assetListItemJson(id: id, tag: 'A-$id')),
    ],
    total: total ?? count,
    savedAt: _time,
  );

  group('T07 saklama (FR-63)', () {
    test('yazılan liste, toplam ve zaman aynen okunur', () async {
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(3, total: 245));
      final saved = (await assets().read())!;
      expect([for (final a in saved.items) a.assetTag], ['A-1', 'A-2', 'A-3']);
      expect(saved.total, 245);
      expect(saved.savedAt, _time);
    });

    test('en çok ilk 20 satır saklanır, toplam değişmez', () async {
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(45));
      final saved = (await assets().read())!;
      expect(saved.items, hasLength(20));
      expect(saved.total, 45);
    });

    test('anahtarda kullanıcı numarası ve rol var', () async {
      cache.open(userId: 12, role: UserRole.itStaff);
      await assets().write(list(1));
      expect(storage.data.keys.single, contains('_12_IT_STAFF_assets'));
    });

    for (final (name, text) in [
      ('JSON değil', 'bozuk{'),
      ('başka biçim', '[1, 2]'),
      (
        'zorunlu alan eksik',
        '{"savedAt":"2026-12-25T11:30:00Z","total":1,'
            '"items":[{"assetId":1}]}',
      ),
    ]) {
      test('okunamayan kopya silinir ve yok sayılır: $name', () async {
        cache.open(userId: 12, role: UserRole.admin);
        await assets().write(list(1));
        storage.data[storage.data.keys.single] = text;
        expect(await assets().read(), isNull);
        expect(storage.data, isEmpty);
      });
    }

    test('depo çalışmazsa hata fırlatılmaz', () async {
      storage.fails = true;
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(1));
      expect(await assets().read(), isNull);
      await assets().delete();
      await cache.close();
    });
  });

  group('T07 hassas alan saklanmaz (FR-63, NFR-06)', () {
    test('bakım: maliyet, firma, açıklama ve parça yazılmaz', () {
      final json = MaintenanceItem.fromJson(
        maintenanceJson(
          cost: 987654,
          serviceProvider: 'GIZLI-FIRMA',
          description: 'GIZLI-ACIKLAMA',
          partsReplaced: 'GIZLI-PARCA',
        ),
      ).toCacheJson();
      final text = jsonEncode(json);
      expect(text, isNot(contains('987654')));
      expect(text, isNot(contains('GIZLI')));
      expect(json.keys, isNot(contains('cost')));
      expect(MaintenanceItem.fromJson(json).assetTag, 'A-0001');
    });

    test('cihaz: seri numarası, konum ve garanti tarihi yazılmaz', () {
      final text = jsonEncode(
        AssetListItem.fromJson(assetListItemJson()).toCacheJson(),
      );
      expect(text, isNot(contains('SN-DL-0001')));
      expect(text, isNot(contains('A Blok')));
      expect(text, isNot(contains('2027-11-20')));
      expect(text.toLowerCase(), isNot(contains('price')));
    });

    test('zimmet: not, hasar açıklaması ve seri numarası yazılmaz', () {
      final json = Assignment.fromJson(
        assignmentJson(
          acknowledged: true,
          returnType: 'TRANSFER',
          returnCondition: 'DAMAGED',
          damageDescription: 'GIZLI-HASAR',
          notes: 'GIZLI-NOT',
        ),
      ).toCacheJson();
      final text = jsonEncode(json);
      expect(text, isNot(contains('GIZLI')));
      expect(text, isNot(contains('SN-1')));
      expect(Assignment.fromJson(json).state, AssignmentState.transferred);
    });
  });

  test('T07 satırda görünen alanlar beş listede de korunur (FR-63)', () {
    final asset = AssetListItem.fromJson(
      AssetListItem.fromJson(assetListItemJson()).toCacheJson(),
    );
    expect(
      (asset.title, asset.categoryName, asset.holderName, asset.status),
      (
        'Dell Latitude 5440',
        'Dizüstü Bilgisayar',
        'Deneme Kişi',
        AssetStatus.assigned,
      ),
    );

    final ticketBefore = TicketItem.fromJson(ticketItemJson());
    final ticket = TicketItem.fromJson(ticketBefore.toCacheJson());
    expect(
      (ticket.title, ticket.requesterName, ticket.assigneeName, ticket.status),
      (
        ticketBefore.title,
        ticketBefore.requesterName,
        ticketBefore.assigneeName,
        ticketBefore.status,
      ),
    );
    expect(ticket.ageText, ticketBefore.ageText);
    expect(ticket.priority, ticketBefore.priority);

    for (final returnType in [null, 'RETURN', 'TRANSFER']) {
      final before = Assignment.fromJson(
        assignmentJson(returnType: returnType),
      );
      final after = Assignment.fromJson(before.toCacheJson());
      expect(
        (after.state, after.assetName, after.employeeName, after.assignedAt),
        (
          before.state,
          before.assetName,
          before.employeeName,
          before.assignedAt,
        ),
      );
      expect(after.returnedAt, before.returnedAt);
    }

    final maintenance = MaintenanceItem.fromJson(
      MaintenanceItem.fromJson(maintenanceJson(overdue: true)).toCacheJson(),
    );
    expect(maintenance.isOverdue, isTrue);
    expect(maintenance.assigneeName, 'Mehmet Kaya');
    // Saatsiz tarih: bir gün kaymamalı.
    expect(maintenance.scheduledDate, DateTime(2026, 12, 30));

    for (final row in allNotificationTypes()) {
      final before = AppNotification.fromJson(row);
      final after = AppNotification.fromJson(before.toCacheJson());
      expect(
        (after.type, after.severity, after.title, after.message, after.isRead),
        (
          before.type,
          before.severity,
          before.title,
          before.message,
          before.isRead,
        ),
      );
      expect(
        (after.createdAt, after.ticketId, after.assetId, after.maintenanceId),
        (
          before.createdAt,
          before.ticketId,
          before.assetId,
          before.maintenanceId,
        ),
      );
    }
  });

  group('T10 kopyanın sahibi (FR-63)', () {
    test('oturum doğrulanmadan okunmaz ve yazılmaz', () async {
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(1));

      // Uygulama yeniden açıldı; /auth/me henüz cevap vermedi.
      final restarted = ListCache(storage);
      final early = assets(restarted);
      expect(await early.read(), isNull);
      await early.write(list(2));
      expect(jsonDecode(storage.data.values.single)['total'], 1);

      restarted.open(userId: 12, role: UserRole.admin);
      expect((await assets(restarted).read())!.total, 1);
      expect(await early.read(), isNull, reason: 'oturumdan önce alınmıştı');
    });

    test('çıkışta bütün kopyalar silinir', () async {
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(1));
      await cache.close();
      expect(storage.data, isEmpty);
      expect(await assets().read(), isNull);
    });

    test('çıkıştan sonra gelen geç cevap yazılmaz', () async {
      cache.open(userId: 12, role: UserRole.admin);
      final old = assets();
      await cache.close();
      await old.write(list(1));
      cache.open(userId: 13, role: UserRole.admin);
      await old.write(list(1));
      expect(storage.data, isEmpty);
      expect(await old.read(), isNull);
    });

    test('yazma sürerken çıkılırsa kopya kalmaz', () async {
      cache.open(userId: 12, role: UserRole.admin);
      final writing = assets().write(list(1));
      final closing = cache.close();
      await Future.wait([writing, closing]);
      expect(storage.data, isEmpty);
    });

    test('başka kullanıcı görmez, öncekinin kopyası silinir', () async {
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(1));
      // Çıkış silmeye yetişemeden uygulama kapandı, sonra başkası girdi.
      final next = ListCache(storage)..open(userId: 1, role: UserRole.admin);
      expect(await assets(next).read(), isNull);
      expect(storage.data, isEmpty);
    });

    test('aynı kullanıcının rolü değişince eski rolün kopyası silinir '
        '(FR-09)', () async {
      cache.open(userId: 12, role: UserRole.itStaff);
      final old = assets();
      await old.write(list(1));
      cache.open(userId: 12, role: UserRole.employee);
      expect(await old.read(), isNull);
      expect(await assets().read(), isNull);
      expect(storage.data, isEmpty);
    });

    test('aynı kullanıcı yeniden bildirilince kopya durur', () async {
      cache.open(userId: 12, role: UserRole.admin);
      final copy = assets();
      await copy.write(list(1));
      cache.open(userId: 12, role: UserRole.admin);
      expect(await copy.read(), isNotNull);
    });

    test('tema ve tanıtım gibi başka anahtarlara dokunulmaz', () async {
      storage.data['theme_mode'] = 'dark';
      cache.open(userId: 12, role: UserRole.admin);
      await assets().write(list(1));
      await cache.close();
      expect(storage.data, {'theme_mode': 'dark'});
    });
  });
}
