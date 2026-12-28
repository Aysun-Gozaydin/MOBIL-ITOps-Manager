import 'enums.dart';

/// Kullanıcı hesabı (backend `UserResponse`): oturumdaki kişi (`GET /auth/me`) ve yönetim ekranları
/// (`GET /users`).
class User {
  const User({
    required this.id,
    required this.employeeId,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.accountStatus,
    required this.mustChangePassword,
    required this.createdAt,
    this.phone,
    this.jobTitle,
    this.lastLoginAt,
    this.approvedAt,
    this.approvedById,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final lastLoginAt = json['lastLoginAt'] as String?;
    final approvedAt = json['approvedAt'] as String?;
    return User(
      id: (json['userId'] as num).toInt(),
      employeeId: (json['employeeId'] as num).toInt(),
      email: json['email'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      phone: json['phone'] as String?,
      jobTitle: json['jobTitle'] as String?,
      role: UserRole.fromApi(json['role'] as String),
      accountStatus: AccountStatus.fromApi(json['accountStatus'] as String),
      mustChangePassword: json['mustChangePassword'] as bool,
      lastLoginAt: lastLoginAt == null ? null : DateTime.parse(lastLoginAt),
      createdAt: DateTime.parse(json['createdAt'] as String),
      approvedAt: approvedAt == null ? null : DateTime.parse(approvedAt),
      approvedById: (json['approvedById'] as num?)?.toInt(),
    );
  }

  final int id;
  final int employeeId;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? jobTitle;
  final UserRole role;
  final AccountStatus accountStatus;

  /// Doğruysa kullanıcı parolasını değiştirmeden başka ekrana geçemez (FR-04).
  final bool mustChangePassword;

  final DateTime? lastLoginAt;

  /// Hesabın açıldığı zaman.
  final DateTime createdAt;

  /// Hiç onaylanmadıysa null; kapalı hesapta "reddedildi" anlamına gelir (FR-49).
  final DateTime? approvedAt;
  final int? approvedById;

  String get fullName => '$firstName $lastName';

  /// Yalnızca parola zorunluluğu değişmiş kopya.
  User withMustChangePassword(bool value) => User(
    id: id,
    employeeId: employeeId,
    email: email,
    firstName: firstName,
    lastName: lastName,
    phone: phone,
    jobTitle: jobTitle,
    role: role,
    accountStatus: accountStatus,
    mustChangePassword: value,
    lastLoginAt: lastLoginAt,
    createdAt: createdAt,
    approvedAt: approvedAt,
    approvedById: approvedById,
  );
}
