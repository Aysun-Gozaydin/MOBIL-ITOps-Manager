/// Departman: `GET /departments`.
class Department {
  const Department({
    required this.id,
    required this.name,
    required this.active,
  });

  factory Department.fromJson(Map<String, dynamic> json) => Department(
    id: (json['departmentId'] as num).toInt(),
    name: json['name'] as String,
    active: json['active'] as bool,
  );

  final int id;
  final String name;
  final bool active;
}
