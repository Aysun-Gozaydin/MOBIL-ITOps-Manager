/// Zimmet formunda seçilen çalışan: `GET /employees` (FR-24, FR-27).
/// Cevaptaki e-posta ve telefon bu ekranda gerekmediği için okunmaz.
class EmployeeOption {
  const EmployeeOption({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.departmentName,
    this.jobTitle,
  });

  factory EmployeeOption.fromJson(Map<String, dynamic> json) => EmployeeOption(
    id: (json['employeeId'] as num).toInt(),
    firstName: json['firstName'] as String,
    lastName: json['lastName'] as String,
    departmentName: json['departmentName'] as String,
    jobTitle: json['jobTitle'] as String?,
  );

  final int id;
  final String firstName;
  final String lastName;
  final String departmentName;
  final String? jobTitle;

  String get fullName => '$firstName $lastName';
}
