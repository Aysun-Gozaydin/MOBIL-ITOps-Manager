import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/health_info.dart';

void main() {
  test('canlı backend cevabı (2026-12-18) modele çevrilir', () {
    // https://mobil-itops-manager.onrender.com/api/health cevabının aynısı.
    const body =
        '{"status":"UP","database":"neondb","serverVersion":"18.7 (fc890652)",'
        '"departmentCount":10,"employeeCount":60,"assetCategoryCount":7}';
    final health = HealthInfo.fromJson(
      jsonDecode(body) as Map<String, dynamic>,
    );
    expect(health.isUp, isTrue);
    expect(health.database, 'neondb');
    expect(health.serverVersion, '18.7 (fc890652)');
    expect(health.departmentCount, 10);
    expect(health.employeeCount, 60);
    expect(health.assetCategoryCount, 7);
  });
}
