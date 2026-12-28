/// Backend cevap biçiminde bakım örnekleri (alan adları `MaintenanceDtos`'tan).
Map<String, dynamic> maintenanceJson({
  int id = 5,
  int assetId = 1,
  String assetTag = 'A-0001',
  String type = 'PREVENTIVE',
  String status = 'PLANNED',
  String scheduledDate = '2026-12-30',
  String? startedDate,
  String? completedDate,
  int? assignedToId = 3,
  String? assigneeName = 'Mehmet Kaya',
  num? cost,
  bool coveredByWarranty = false,
  String? serviceProvider,
  String? description = 'Toz temizliği',
  String? partsReplaced,
  int? ticketId,
  int? faultId,
  bool overdue = false,
}) => {
  'maintenanceId': id,
  'assetId': assetId,
  'assetTag': assetTag,
  'assetModel': 'Dell Latitude 5440',
  'maintenanceType': type,
  'status': status,
  'scheduledDate': scheduledDate,
  'startedDate': startedDate,
  'completedDate': completedDate,
  'assignedToId': assignedToId,
  'assigneeName': assigneeName,
  'cost': cost,
  'coveredByWarranty': coveredByWarranty,
  'serviceProvider': serviceProvider,
  'description': description,
  'partsReplaced': partsReplaced,
  'ticketId': ticketId,
  'faultId': faultId,
  'overdue': overdue,
  'updatedAt': '2026-12-20T08:00:00Z',
};

Map<String, dynamic> maintenanceEventJson(
  String newStatus, {
  int id = 1,
  String? oldStatus,
  String changedAt = '2026-12-20T08:00:00Z',
}) => {
  'historyId': id,
  'oldStatus': oldStatus,
  'newStatus': newStatus,
  'changedByName': 'Elif Demir',
  'changedAt': changedAt,
};

Map<String, dynamic> maintenanceDetailJson([
  Map<String, dynamic>? maintenance,
  List<Map<String, dynamic>>? history,
]) => {
  'maintenance': maintenance ?? maintenanceJson(),
  'history': history ?? [maintenanceEventJson('PLANNED')],
};
