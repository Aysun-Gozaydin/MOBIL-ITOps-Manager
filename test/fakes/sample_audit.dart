/// `GET /audit-logs` satırı. Saatler harness saatine (2026-12-26 10:00) göredir.
Map<String, dynamic> auditEntryJson({
  int id = 1,
  String action = 'ROLE_CHANGE',
  String entity = 'users',
  int? entityId = 110,
  String? actor = 'Ahmet Yılmaz',
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
  DateTime? at,
}) => {
  'auditId': id,
  'actorUserId': actor == null ? null : 1,
  'actorName': actor,
  'action': action,
  'entityType': entity,
  'entityId': entityId,
  'oldValues': before,
  'newValues': after,
  'createdAt': (at ?? DateTime(2026, 12, 26, 9, 32)).toUtc().toIso8601String(),
};

/// En yeni üstte: iki bugün, bir dün, bir geçen haftadan.
List<Map<String, dynamic>> auditJson() => [
  auditEntryJson(
    id: 4,
    before: {'role': 'EMPLOYEE'},
    after: {'role': 'IT_STAFF'},
  ),
  auditEntryJson(
    id: 3,
    action: 'UPDATE',
    entity: 'asset_categories',
    entityId: 5,
    actor: 'Deniz Kurt',
    before: {
      'name': 'Telefon',
      'specType': 'NONE',
      'maintenanceIntervalDays': null,
    },
    after: {
      'name': 'Telefon',
      'specType': 'NONE',
      'maintenanceIntervalDays': 365,
    },
    at: DateTime(2026, 12, 26, 8, 5),
  ),
  auditEntryJson(
    id: 2,
    action: 'LOGIN_FAILED',
    entityId: null,
    actor: null,
    after: {'reason': 'UNKNOWN_EMAIL', 'email': 'yok@ornek.local'},
    at: DateTime(2026, 12, 25, 14, 32),
  ),
  auditEntryJson(
    action: 'LOGIN_SUCCESS',
    entityId: 1,
    at: DateTime(2026, 12, 18, 11),
  ),
];
