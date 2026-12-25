import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/asset_event.dart';

import '../fakes/sample_assets.dart';

void main() {
  test('T01 olay değerleri Türkçe gösterilir, ham değer kalmaz (FR-21)', () {
    // Beklenenler docs/modules/assets.md "Yaşam döngüsü olayları" tablosundan elle yazıldı.
    const cases = [
      ('CREATED', null, null, 'Kaydedildi', null),
      ('ASSIGNED', null, 'NEW', 'Zimmetlendi', 'Fiziksel durum: Yeni'),
      ('RETURNED', null, 'DAMAGED', 'İade alındı', 'Fiziksel durum: Hasarlı'),
      ('TRANSFERRED', null, 'GOOD', 'Devredildi', 'Fiziksel durum: İyi'),
      ('LOCATION', null, null, 'Konum değişti', null),
      ('FAULT', null, 'CRITICAL', 'Arıza bildirildi', 'Önem: Kritik'),
      (
        'FAULT_CLOSED',
        null,
        'UNRESOLVED',
        'Arıza kapandı',
        'Durum: Çözülemedi',
      ),
      ('WARRANTY_SENT', null, null, 'Garantiye gönderildi', null),
      (
        'WARRANTY_RETURNED',
        null,
        'REJECTED',
        'Garantiden döndü',
        'Sonuç: Reddedildi',
      ),
      ('TICKET', null, 'IN_PROGRESS', 'Talep açıldı', 'Durum: İşlemde'),
    ];
    for (final (type, from, to, label, change) in cases) {
      final event = AssetEvent.fromJson(
        assetEventJson(type, from: from, to: to),
      );
      expect(event.type.label, label);
      expect(event.change, change, reason: type);
    }
    final maintenance = AssetEvent.fromJson(
      assetEventJson(
        'MAINTENANCE',
        subject: 'PREVENTIVE',
        from: 'PLANNED',
        to: 'IN_PROGRESS',
      ),
    );
    expect(maintenance.subject, 'Önleyici bakım');
    expect(maintenance.change, 'Durum: Planlandı → Devam ediyor');
  });

  test('T01 boş metin null olur, bilinmeyen değer hatadır (FR-21)', () {
    final event = AssetEvent.fromJson(assetEventJson('CREATED', subject: ''));
    expect(event.subject, isNull);
    for (final bad in [
      assetEventJson('YOK'),
      assetEventJson('TICKET', to: 'YOK'),
    ]) {
      expect(() => AssetEvent.fromJson(bad), throwsFormatException);
    }
  });
}
