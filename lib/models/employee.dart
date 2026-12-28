/// Çalışan kaydı: `GET /employees` (FR-24, FR-27, FR-48, FR-52, FR-53). E-posta ve telefon
/// kullanıcı cevabında da vardır, burada okunmaz.
class EmployeeOption {
  const EmployeeOption({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.departmentName,
    required this.departmentId,
    required this.isActive,
    this.jobTitle,
  });

  factory EmployeeOption.fromJson(Map<String, dynamic> json) => EmployeeOption(
    id: (json['employeeId'] as num).toInt(),
    firstName: json['firstName'] as String,
    lastName: json['lastName'] as String,
    departmentName: json['departmentName'] as String,
    departmentId: (json['departmentId'] as num).toInt(),
    isActive: json['active'] as bool,
    jobTitle: json['jobTitle'] as String?,
  );

  final int id;
  final String firstName;
  final String lastName;
  final String departmentName;
  final int departmentId;

  /// Pasif çalışanın hesabı açılamaz (FR-51).
  final bool isActive;
  final String? jobTitle;

  String get fullName => '$firstName $lastName';
}
