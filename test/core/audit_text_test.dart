import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/audit_text.dart';
import 'package:itops_mobile/core/formatters.dart';
import 'package:itops_mobile/models/audit_entry.dart';

import '../fakes/sample_audit.dart';

AuditEntry _entry({
  String action = 'UPDATE',
  String entity = 'users',
  int? entityId = 5,
  String? actor = 'Ahmet Yılmaz',
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
}) => AuditEntry.fromJson(
  auditEntryJson(
    action: action,
    entity: entity,
    entityId: entityId,
    actor: actor,
    before: before,
    after: after,
  ),
);

/// Yeni tarafın "etiket: değer" satırları.
List<String> _values(String entity, Map<String, dynamic> after) => [
  for (final change in auditChanges(
    _entry(entity: entity, after: after),
  ).changed)
    '${change.label}: ${change.after}',
];

void main() {
  setUpAll(initializeFormatters);

  test('T14 11 işlem; bilinmeyen işlem ham adıyla (FR-61)', () {
    const labels = {
      'CREATE': 'Eklendi',
      'UPDATE': 'Güncellendi',
      'STATUS_CHANGE': 'Durum değiştirildi',
      'ASSIGN': 'Zimmetlendi',
      'RETURN': 'İade alındı',
      'DELETE': 'Silindi',
      'LOGIN_SUCCESS': 'Giriş yapıldı',
      'LOGIN_FAILED': 'Giriş başarısız',
      'ROLE_CHANGE': 'Rol değiştirildi',
      'PASSWORD_RESET': 'Parola sıfırlandı',
      'DEACTIVATE': 'Pasife alındı',
      'ARCHIVE': 'ARCHIVE',
    };
    labels.forEach((action, label) {
      expect(auditActionLabel(_entry(action: action)), label);
    });
    expect(AuditAction.values, hasLength(11));
  });

  test('T14 kayıt türü ve numarası (FR-61)', () {
    // Backend'in yazdığı bütün türler (servislerdeki ENTITY_TYPE ve AssetSpecRepository.table).
    const labels = {
      'users': 'Kullanıcı',
      'assets': 'Cihaz',
      'asset_location_history': 'Cihaz konumu',
      'computer_specs': 'Bilgisayar özellikleri',
      'printer_specs': 'Yazıcı özellikleri',
      'network_device_specs': 'Ağ cihazı özellikleri',
      'monitor_specs': 'Monitör özellikleri',
      'asset_categories': 'Kategori',
      'assignments': 'Zimmet',
      'support_tickets': 'Talep',
      'ticket_comments': 'Talep yorumu',
      'maintenance_records': 'Bakım',
      'fault_records': 'Arıza kaydı',
      'warranty_service_records': 'Garanti servisi',
      'suppliers': 'Tedarikçi',
      'purchases': 'Satın alma',
      'notifications': 'Bildirim',
      'yeni_tablo': 'yeni_tablo',
    };
    labels.forEach((type, label) => expect(auditEntityLabel(type), label));
    expect(auditRecordLabel(_entry()), 'Kullanıcı #5');
    expect(
      auditRecordLabel(_entry(entity: 'notifications', entityId: null)),
      'Bildirim',
    );
  });

  test('T14 işlemi yapan: ad, bilinmeyen kullanıcı, sistem (FR-61)', () {
    expect(auditActorLabel(_entry()), 'Ahmet Yılmaz');
    expect(
      auditActorLabel(_entry(action: 'LOGIN_FAILED', actor: null)),
      'Bilinmeyen kullanıcı',
    );
    expect(auditActorLabel(_entry(action: 'CREATE', actor: null)), 'Sistem');
  });

  test('T14 "status" her kayıt türünde kendi enum\'uyla (FR-61)', () {
    const cases = {
      'assets': ('IN_MAINTENANCE', 'Bakımda'),
      'support_tickets': ('IN_PROGRESS', 'İşlemde'),
      'maintenance_records': ('IN_PROGRESS', 'Devam ediyor'),
      'fault_records': ('UNRESOLVED', 'Çözülemedi'),
      'warranty_service_records': ('SENT', 'Gönderildi'),
    };
    cases.forEach((entity, value) {
      expect(_values(entity, {'status': value.$1}), ['Durum: ${value.$2}']);
    });
  });

  test('T14 alan ve değer çevirisi (FR-61)', () {
    expect(_values('users', {'role': 'IT_STAFF', 'accountStatus': 'ACTIVE'}), [
      'Rol: BT Personeli',
      'Hesap durumu: Aktif',
    ]);
    expect(_values('users', {'reason': 'BAD_PASSWORD'}), [
      'Neden: Yanlış parola',
    ]);
    expect(
      _values('maintenance_records', {
        'maintenanceType': 'PREVENTIVE',
        'scheduledDate': '2026-12-28',
        'cost': '1500.50',
        'coveredByWarranty': false,
        'assignedToId': 61,
      }),
      [
        'Bakım türü: Önleyici bakım',
        'Planlanan tarih: 28.12.2026',
        'Maliyet: 1.500,50 ₺',
        'Garanti kapsamında: Hayır',
        'Sorumlu: #61',
      ],
    );
    expect(
      _values('assignments', {
        'type': 'TRANSFER',
        'condition': 'GOOD',
        'fromEmployeeId': 64,
      }),
      ['İşlem türü: Devir', 'Fiziksel durum: İyi', 'Devreden: #64'],
    );
  });

  test('T14 bilinmeyen alan ve değer gizlenmez (FR-61)', () {
    expect(_values('assets', {'yeniAlan': 'X1', 'status': 'LOST'}), [
      'yeniAlan: X1',
      'Durum: LOST',
    ]);
  });

  test('T14 null ve "null" metni "Boş" (FR-61)', () {
    final (:changed, :unchanged) = auditChanges(
      _entry(
        entity: 'assignments',
        before: {'returnedAt': 'null'},
        after: {'notes': null},
      ),
    );
    expect(changed, [
      (label: 'İade zamanı', before: 'Boş', after: null),
      (label: 'Not', before: null, after: 'Boş'),
    ]);
    expect(unchanged, isEmpty);
  });

  test('T14 iç içe teknik özellikler alanlarına açılır, birimiyle (FR-61)', () {
    expect(
      _values('assets', {
        'brand': 'Dell',
        'specs': {'ramGb': 16, 'computerKind': 'LAPTOP', 'cpu': null},
      }),
      ['Marka: Dell', 'RAM: 16 GB', 'Bilgisayar türü: Dizüstü', 'İşlemci: Boş'],
    );
    expect(_values('assets', {'specs': <String, dynamic>{}}), [
      'Teknik özellikler: Boş',
    ]);
  });

  test('T14 değişen ve değişmeyen alanlar ayrılır (FR-61)', () {
    final (:changed, :unchanged) = auditChanges(
      _entry(
        entity: 'asset_categories',
        before: {'name': 'Telefon', 'maintenanceIntervalDays': null},
        after: {'name': 'Telefon', 'maintenanceIntervalDays': 365},
      ),
    );
    expect(changed, [
      (label: 'Bakım aralığı (gün)', before: 'Boş', after: '365'),
    ]);
    expect(unchanged, [(label: 'Ad', before: 'Telefon', after: 'Telefon')]);
  });
}
