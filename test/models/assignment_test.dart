import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/assignment.dart';
import 'package:itops_mobile/models/employee.dart';
import 'package:itops_mobile/models/enums.dart';

import '../fakes/sample_assignments.dart';

void main() {
  test('T01 aktif zimmetin alanları okunur (FR-22, FR-23)', () {
    final a = Assignment.fromJson(assignmentJson());
    expect((a.id, a.assetId, a.employeeId), (7, 1, 34));
    expect((a.assetTag, a.assetName), ('A-0001', 'Dell Latitude 5440'));
    expect((a.categoryName, a.serialNumber), ('Laptop', 'SN-1'));
    expect(a.assetStatus, AssetStatus.assigned);
    expect(
      (a.employeeName, a.departmentName, a.employeeTitle),
      ('Deneme Kişi', 'Muhasebe', 'Uzman'),
    );
    expect(a.assignedAt, DateTime.utc(2026, 12, 20, 7));
    expect(a.assignedByName, 'Mehmet Kaya');
    expect(a.deliveryCondition, PhysicalCondition.good);
    expect(a.notes, 'Çantasıyla verildi');
    expect(
      (a.acknowledgedAt, a.returnedAt, a.returnedByName, a.returnCondition),
      (null, null, null, null),
    );
  });

  test('T01 iade alanları okunur (FR-26)', () {
    final a = Assignment.fromJson(
      assignmentJson(
        acknowledged: true,
        returnType: 'RETURN',
        returnCondition: 'DAMAGED',
        damageDescription: 'Ekran kırık',
      ),
    );
    expect(a.acknowledgedAt, DateTime.utc(2026, 12, 20, 8, 30));
    expect(a.returnedAt, DateTime.utc(2026, 12, 26, 13));
    expect(a.returnedByName, 'Ahmet Yılmaz');
    expect(a.returnCondition, PhysicalCondition.damaged);
    expect(a.damageDescription, 'Ekran kırık');
  });

  test('T01 durum tarihlerden çıkarılır (FR-22, FR-25)', () {
    AssignmentState state({bool acknowledged = false, String? returnType}) =>
        Assignment.fromJson(
          assignmentJson(acknowledged: acknowledged, returnType: returnType),
        ).state;

    expect(state(), AssignmentState.pending);
    expect(state(acknowledged: true), AssignmentState.received);
    // Onaylanmadan da iade alınabilir veya devredilebilir.
    for (final acknowledged in [true, false]) {
      expect(
        state(acknowledged: acknowledged, returnType: 'RETURN'),
        AssignmentState.returned,
      );
      expect(
        state(acknowledged: acknowledged, returnType: 'TRANSFER'),
        AssignmentState.transferred,
      );
    }
    expect(AssignmentState.values.where((s) => s.isActive), [
      AssignmentState.pending,
      AssignmentState.received,
    ]);
  });

  test('T01 zorunlu alan eksikse veya değer bilinmiyorsa hata olur', () {
    for (final key in [
      'assignmentId',
      'assetId',
      'assetTag',
      'categoryName',
      'brand',
      'model',
      'assetStatus',
      'employeeId',
      'employeeName',
      'departmentName',
      'assignedAt',
      'assignedByName',
      'deliveryCondition',
    ]) {
      final json = assignmentJson()..remove(key);
      expect(() => Assignment.fromJson(json), throwsA(anything), reason: key);
    }
    for (final (key, value) in [
      ('assetStatus', 'LOST'),
      ('deliveryCondition', 'OK'),
      ('returnType', 'GIFT'),
      ('returnType', null),
      ('returnCondition', 'OK'),
    ]) {
      final json = {...assignmentJson(returnType: 'RETURN'), key: value};
      expect(
        () => Assignment.fromJson(json),
        throwsFormatException,
        reason: '$key: $value',
      );
    }
  });

  test('T01 çalışan seçeneği okunur, unvan boş olabilir (FR-24)', () {
    final employee = EmployeeOption.fromJson(employeeJson(jobTitle: null));
    expect((employee.id, employee.fullName), (34, 'Deneme Kişi'));
    expect((employee.departmentName, employee.jobTitle), ('Muhasebe', null));
    expect(
      () => EmployeeOption.fromJson(employeeJson()..remove('departmentName')),
      throwsA(anything),
    );
  });
}
