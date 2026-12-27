import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/assignment.dart';
import 'package:itops_mobile/models/enums.dart';

import '../fakes/sample_assignments.dart';
import '../fakes/sample_user.dart';

const _roles = ['ADMIN', 'IT_STAFF', 'EMPLOYEE'];
const _staffRoles = [UserRole.admin, UserRole.itStaff];

Assignment _assignment({
  int employeeId = 34,
  bool acknowledged = false,
  String? returnType,
  String assetStatus = 'ASSIGNED',
}) => Assignment.fromJson(
  assignmentJson(
    employeeId: employeeId,
    acknowledged: acknowledged,
    returnType: returnType,
    assetStatus: assetStatus,
  ),
);

void main() {
  test('T03 teslimi yalnızca cihazı alan kişi, bir kez onaylar (FR-25)', () {
    for (final role in _roles) {
      final user = sampleUser(role: role);
      expect(canAcknowledge(user, _assignment()), isTrue, reason: role);
      // Başkasının zimmeti. 12, örnek kullanıcının kullanıcı numarasıdır; çalışan numarası değildir.
      for (final other in [12, 40]) {
        expect(
          canAcknowledge(user, _assignment(employeeId: other)),
          isFalse,
          reason: '$role $other',
        );
      }
      expect(canAcknowledge(user, _assignment(acknowledged: true)), isFalse);
      for (final type in ['RETURN', 'TRANSFER']) {
        expect(canAcknowledge(user, _assignment(returnType: type)), isFalse);
      }
    }
  });

  test('T03 aktif zimmet, cihazın durumu ne olursa olsun iade alınır '
      '(FR-26)', () {
    for (final status in AssetStatus.values) {
      for (final acknowledged in [true, false]) {
        final active = _assignment(
          assetStatus: status.apiValue,
          acknowledged: acknowledged,
        );
        expect(UserRole.values.where((r) => canReturn(r, active)), _staffRoles);
      }
    }
    for (final type in ['RETURN', 'TRANSFER']) {
      final closed = _assignment(returnType: type);
      expect(UserRole.values.where((r) => canReturn(r, closed)), isEmpty);
    }
  });

  test('T03 devir yalnızca cihaz "Zimmetli" iken olur (FR-27)', () {
    for (final status in AssetStatus.values) {
      final active = _assignment(assetStatus: status.apiValue);
      expect(
        UserRole.values.where((r) => canTransfer(r, active)),
        status == AssetStatus.assigned ? _staffRoles : isEmpty,
        reason: status.name,
      );
    }
    // Kapanmış zimmetin cihazı başkasına zimmetli olabilir.
    final closed = _assignment(returnType: 'TRANSFER');
    expect(UserRole.values.where((r) => canTransfer(r, closed)), isEmpty);
  });

  test('T03 yalnızca müsait ve kişisel cihaz zimmetlenir (FR-24)', () {
    for (final status in AssetStatus.values) {
      expect(
        UserRole.values.where((r) => canAssignAsset(r, status, null)),
        status == AssetStatus.available ? _staffRoles : isEmpty,
        reason: status.name,
      );
      expect(
        UserRole.values.where((r) => canAssignAsset(r, status, 3)),
        isEmpty,
        reason: '${status.name}, ortak',
      );
    }
  });

  test('T03 alt adreslerin gerektirdiği işlem (FR-23 - FR-27, R13)', () {
    expect(actionForPath('/assignments/new'), AppAction.assignmentCreate);
    expect(actionForPath('/assignments/7'), AppAction.assignmentView);
    expect(actionForPath('/assignments/7/return'), AppAction.assignmentReturn);
    expect(
      actionForPath('/assignments/7/transfer'),
      AppAction.assignmentTransfer,
    );
    expect(actionForPath('/assignments'), isNull);
  });
}
