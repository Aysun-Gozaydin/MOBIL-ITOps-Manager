/// `GET /api/health` cevabı (backend `HealthResponse`).
class HealthInfo {
  const HealthInfo({
    required this.status,
    required this.database,
    required this.serverVersion,
    required this.departmentCount,
    required this.employeeCount,
    required this.assetCategoryCount,
  });

  factory HealthInfo.fromJson(Map<String, dynamic> json) => HealthInfo(
    status: json['status'] as String,
    database: json['database'] as String,
    serverVersion: json['serverVersion'] as String,
    departmentCount: (json['departmentCount'] as num).toInt(),
    employeeCount: (json['employeeCount'] as num).toInt(),
    assetCategoryCount: (json['assetCategoryCount'] as num).toInt(),
  );

  final String status;
  final String database;
  final String serverVersion;
  final int departmentCount;
  final int employeeCount;
  final int assetCategoryCount;

  bool get isUp => status == 'UP';
}
