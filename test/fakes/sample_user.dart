import 'package:itops_mobile/models/user.dart';

/// Backend `UserResponse` biçiminde örnek cevap (alan adları kaynak koddan).
Map<String, dynamic> userJson({
  String role = 'EMPLOYEE',
  bool mustChangePassword = false,
}) => {
  'userId': 12,
  'employeeId': 34,
  'email': 'deneme@ornek.local',
  'firstName': 'Deneme',
  'lastName': 'Kişi',
  'phone': '0532 000 00 00',
  'jobTitle': 'Uzman',
  'role': role,
  'accountStatus': 'ACTIVE',
  'mustChangePassword': mustChangePassword,
  'lastLoginAt': '2026-12-25T09:30:00.123456+03:00',
  'approvedById': 1,
  'approvedAt': '2026-12-01T09:00:00Z',
  'createdAt': '2026-12-01T08:00:00Z',
};

User sampleUser({String role = 'EMPLOYEE', bool mustChangePassword = false}) =>
    User.fromJson(userJson(role: role, mustChangePassword: mustChangePassword));
