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

/// `GET /users` satırı. Varsayılan: onaylanmış, aktif çalışan.
Map<String, dynamic> accountJson({
  int id = 21,
  int employeeId = 51,
  String firstName = 'Elif',
  String lastName = 'Şahin',
  String? jobTitle = 'Muhasebe Uzmanı',
  String role = 'EMPLOYEE',
  String status = 'ACTIVE',
  bool approved = true,
  bool mustChangePassword = false,
  String? lastLoginAt = '2026-12-25T06:30:00Z',
}) => {
  'userId': id,
  'employeeId': employeeId,
  'email': 'kisi$id@ornek.local',
  'firstName': firstName,
  'lastName': lastName,
  'phone': '0532 000 00 21',
  'jobTitle': jobTitle,
  'role': role,
  'accountStatus': status,
  'mustChangePassword': mustChangePassword,
  'lastLoginAt': lastLoginAt,
  'approvedById': approved ? 1 : null,
  'approvedAt': approved ? '2026-12-02T09:00:00Z' : null,
  'createdAt': '2026-12-01T08:00:00Z',
};

/// Dört durum ve oturumdaki kişi (12). Backend sırasıyla (soyadı).
List<Map<String, dynamic>> accountsJson() => [
  accountJson(
    id: 24,
    employeeId: 54,
    firstName: 'Can',
    lastName: 'Aydın',
    status: 'DISABLED',
  ),
  accountJson(
    id: 23,
    employeeId: 53,
    firstName: 'Derya',
    lastName: 'Bulut',
    status: 'DISABLED',
    approved: false,
    lastLoginAt: null,
  ),
  userJson(role: 'ADMIN'),
  accountJson(
    id: 25,
    employeeId: 55,
    firstName: 'Mert',
    lastName: 'Kaya',
    role: 'IT_STAFF',
    jobTitle: null,
  ),
  accountJson(
    id: 22,
    employeeId: 52,
    firstName: 'Işıl',
    lastName: 'Öztürk',
    status: 'PENDING',
    approved: false,
    lastLoginAt: null,
  ),
  accountJson(),
];
