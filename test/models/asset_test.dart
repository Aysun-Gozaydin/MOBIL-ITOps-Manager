import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/asset_category.dart';
import 'package:itops_mobile/models/department.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/models/page_result.dart';

import '../fakes/sample_assets.dart';

void main() {
  test('T01 liste satırı bütün alanlarıyla okunur (FR-13)', () {
    final asset = AssetListItem.fromJson(assetListItemJson());
    expect(asset.id, 1);
    expect(asset.title, 'Dell Latitude 5440');
    expect(asset.status, AssetStatus.assigned);
    expect(asset.specType, SpecType.computer);
    expect(asset.warrantyState, WarrantyState.active);
    expect(asset.warrantyEndDate, DateTime(2027, 11, 20));
    expect(asset.location, 'A Blok / 2 / 201');
  });

  test('T01 liste satırında isteğe bağlı alanlar boş olabilir (FR-13)', () {
    final json = assetListItemJson();
    for (final key in [
      'serialNumber',
      'holderEmployeeId',
      'holderName',
      'location',
      'warrantyEndDate',
    ]) {
      json[key] = null;
    }
    final asset = AssetListItem.fromJson(json);
    expect(asset.serialNumber, isNull);
    expect(asset.holderName, isNull);
    expect(asset.warrantyEndDate, isNull);
  });

  test('T01 zorunlu alan eksikse hata olur, varsayılan uydurulmaz (FR-13)', () {
    for (final key in ['assetId', 'assetTag', 'brand', 'status', 'specType']) {
      final json = assetListItemJson()..remove(key);
      expect(
        () => AssetListItem.fromJson(json),
        throwsA(anything),
        reason: key,
      );
    }
    for (final key in ['assetTag', 'warrantyState', 'specs', 'createdAt']) {
      final json = assetDetailJson()..remove(key);
      expect(() => AssetDetail.fromJson(json), throwsA(anything), reason: key);
    }
  });

  test('T01 enum değerleri çevrilir, bilinmeyen değer hatadır (FR-16)', () {
    void check<T extends ApiEnum>(List<T> values) {
      for (final value in values) {
        expect(enumFromApi(values, value.apiValue), value);
      }
      expect(() => enumFromApi(values, 'YOK'), throwsFormatException);
      expect(() => enumFromApi(values, null), throwsFormatException);
    }

    check(AssetStatus.values);
    check(PhysicalCondition.values);
    check(WarrantyState.values);
    check(SpecType.values);
  });

  test('T01 detay satın alma, konum ve teknik özelliği okur (FR-16)', () {
    final asset = AssetDetail.fromJson(assetDetailJson());
    expect(asset.purchaseId, 42);
    expect(asset.purchasePrice, 38500.50);
    expect(asset.totalMaintenanceCost, 1250);
    expect(asset.activeAssignmentId, 15);
    expect(asset.acknowledgedAt, isNull);
    expect(asset.assignedAt, DateTime.utc(2026, 1, 5, 9));
    expect(asset.currentLocation!.building, 'A Blok');
    expect(asset.currentLocation!.validTo, isNull);
    expect(asset.specs['ramGb'], 16);
  });

  test('T01 EMPLOYEE cevabında fiyat ve satın alma boştur (FR-16)', () {
    final asset = AssetDetail.fromJson(employeeAssetDetailJson());
    expect(asset.purchasePrice, isNull);
    expect(asset.invoiceNumber, isNull);
    expect(asset.totalMaintenanceCost, isNull);
    expect(asset.notes, 'Çantasıyla verildi');
  });

  test('T01 konumu ve teknik özelliği olmayan cihaz okunur (FR-16)', () {
    final asset = AssetDetail.fromJson({
      ...assetDetailJson(),
      'currentLocation': null,
      'specs': <String, dynamic>{},
    });
    expect(asset.currentLocation, isNull);
    expect(asset.specs, isEmpty);
  });

  test('T01 ekran boyutu metin de sayı da gelse sayı olur (FR-16)', () {
    for (final (raw, expected) in [('27', 27), ('23.8', 23.8), (24, 24)]) {
      final asset = AssetDetail.fromJson({
        ...assetDetailJson(),
        'specType': 'MONITOR',
        'specs': {'screenSizeInch': raw, 'panelType': 'IPS'},
      });
      expect(asset.specs['screenSizeInch'], expected);
      expect(asset.specs['panelType'], 'IPS');
    }
  });

  test('T01 sayfa bilgisi ve sonraki sayfa (FR-13)', () {
    PageResult<AssetListItem> page(int page, int totalPages) =>
        PageResult.fromJson(
          pageJson([assetListItemJson()], page: page, totalPages: totalPages),
          AssetListItem.fromJson,
        );
    expect(page(0, 2).hasNext, isTrue);
    expect(page(1, 2).hasNext, isFalse);
    expect(page(0, 0).hasNext, isFalse);
    expect(page(0, 1).content.single.assetTag, 'A-0001');
  });

  test('T01 kategori ve departman okunur (FR-15, FR-17)', () {
    final category = AssetCategory.fromJson({
      'categoryId': 4,
      'name': 'Monitör',
      'specType': 'MONITOR',
      'maintenanceIntervalDays': null,
      'assetCount': 12,
    });
    expect(category.specType, SpecType.monitor);
    final department = Department.fromJson({
      'departmentId': 2,
      'name': 'Muhasebe',
      'description': null,
      'active': true,
      'createdAt': '2025-11-20T08:00:00Z',
    });
    expect(department.active, isTrue);
  });
}
