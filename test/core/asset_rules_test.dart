import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/core/validators.dart';
import 'package:itops_mobile/models/asset_specs.dart';
import 'package:itops_mobile/models/enums.dart';

/// T03 ve T04: docs/modules/assets.md "Form kuralları" ve "Durum geçişleri".
void main() {
  String? price(String text) => Validators.decimal(
    text,
    min: 0,
    minMessage: 'negatif',
    integerDigits: 10,
    fractionDigits: 2,
    digitsMessage: 'basamak',
  );

  SpecField spec(SpecType type, String key) =>
      specFieldsOf(type).singleWhere((f) => f.key == key);

  test('T03 metin sınırı ve bir fazlası (FR-17)', () {
    expect(Validators.maxLength('a' * 30, 30, 'uzun'), isNull);
    expect(Validators.maxLength(' ${'a' * 30} ', 30, 'uzun'), isNull);
    expect(Validators.maxLength('a' * 31, 30, 'uzun'), 'uzun');
  });

  test('T03 fiyat: virgül ve nokta, basamak sınırı (FR-17)', () {
    for (final ok in ['', '0', '38500,50', '38500.5', '9999999999,99']) {
      expect(price(ok), isNull, reason: ok);
    }
    expect(price('-1'), 'negatif');
    expect(price('10000000000'), 'basamak');
    expect(price('1,555'), 'basamak');
    for (final bad in ['abc', '1.250,00', '1e5', '5,', 'NaN']) {
      expect(price(bad), Validators.invalidNumber, reason: bad);
    }
    // Binlik ayırıcı sanılan nokta sessizce 12,5 olmaz.
    expect(price('12.500'), 'basamak');
    expect(Validators.parseNumber('38500,50'), 38500.5);
  });

  test('T03 garanti tarihleri birlikte ve sıralı (FR-17)', () {
    final start = DateTime(2026, 1, 1);
    expect(Validators.warranty(null, null), isNull);
    expect(Validators.warranty(start, start), isNull);
    expect(Validators.warranty(start, null), contains('birlikte'));
    expect(Validators.warranty(null, start), contains('birlikte'));
    expect(
      Validators.warranty(start, DateTime(2025, 12, 31)),
      'Garanti bitiş tarihi başlangıç tarihinden önce olamaz',
    );
  });

  test('T03 IP ve MAC adresi (FR-17)', () {
    for (final ok in ['', '10.0.0.1', 'fe80::1']) {
      expect(Validators.ipAddress(ok), isNull, reason: ok);
    }
    for (final bad in ['abc', '10.0.0', '10.0.0.256', 'sunucu']) {
      expect(Validators.ipAddress(bad), 'Geçersiz IP adresi', reason: bad);
    }
    for (final ok in ['', '00:1A:2B:3C:4D:5E', '00-1a-2b-3c-4d-5e']) {
      expect(Validators.macAddress(ok), isNull, reason: ok);
    }
    for (final bad in ['001A2B3C4D5E', '00:1A:2B:3C:4D', '0G:1A:2B:3C:4D:5E']) {
      expect(Validators.macAddress(bad), 'Geçersiz MAC adresi', reason: bad);
    }
  });

  test('T03 teknik alanların sınırı ve bir fazlası (FR-17)', () {
    const limits = [
      (SpecType.computer, 'cpu', 'İşlemci', 100),
      (SpecType.computer, 'osName', 'İşletim sistemi', 50),
      (SpecType.computer, 'osVersion', 'Sürüm', 50),
      (SpecType.network, 'firmwareVersion', 'Firmware', 50),
      (SpecType.monitor, 'resolution', 'Çözünürlük', 20),
    ];
    for (final (type, key, label, max) in limits) {
      final field = spec(type, key);
      expect(field.validate('a' * max), isNull, reason: key);
      expect(field.validate('a' * (max + 1)), '$label en fazla $max karakter');
    }
    for (final (type, key, label) in const [
      (SpecType.computer, 'ramGb', 'RAM'),
      (SpecType.computer, 'storageGb', 'Depolama'),
      (SpecType.network, 'portCount', 'Port sayısı'),
    ]) {
      final field = spec(type, key);
      expect(field.validate('1'), isNull);
      expect(field.validate('0'), '$label pozitif olmalı');
      expect(field.validate('1,5'), Validators.invalidNumber);
      expect(field.validate('2147483648'), Validators.invalidNumber);
    }
    final size = spec(SpecType.monitor, 'screenSizeInch');
    expect(size.validate('0,1'), isNull);
    expect(size.validate('999,9'), isNull);
    expect(size.validate('0'), 'Ekran boyutu pozitif olmalı');
    for (final bad in ['1000', '23,85']) {
      expect(
        size.validate(bad),
        'Ekran boyutu en fazla 3 basamak ve 1 ondalık',
      );
    }
    expect(size.validate('', required: true), 'Ekran boyutu zorunludur');
  });

  test('T04 elle seçilebilen durumlar (FR-19)', () {
    const options = {
      AssetStatus.available: [AssetStatus.faulty, AssetStatus.retired],
      AssetStatus.faulty: [AssetStatus.available, AssetStatus.retired],
      AssetStatus.assigned: <AssetStatus>[],
      AssetStatus.inMaintenance: <AssetStatus>[],
      AssetStatus.retired: <AssetStatus>[],
    };
    for (final status in AssetStatus.values) {
      for (final role in [UserRole.admin, UserRole.itStaff]) {
        expect(selectableStatuses(role, status), options[status]);
      }
      expect(selectableStatuses(UserRole.employee, status), isEmpty);
      // Seçenek yoksa kullanıcıya nedeni yazılır.
      expect(statusLockReason(status) != null, options[status]!.isEmpty);
    }
  });
}
