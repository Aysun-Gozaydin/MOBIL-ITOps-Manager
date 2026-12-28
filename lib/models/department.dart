/// Departman: `GET /departments`.
class Department {
  const Department({
    required this.id,
    required this.name,
    required this.active,
    this.description,
  });

  factory Department.fromJson(Map<String, dynamic> json) => Department(
    id: (json['departmentId'] as num).toInt(),
    name: json['name'] as String,
    active: json['active'] as bool,
    description: json['description'] as String?,
  );

  final int id;
  final String name;

  /// Pasif departman yeni seçimlerde çıkmaz, var olan kayıtlarda adı kalır.
  final bool active;
  final String? description;
}
