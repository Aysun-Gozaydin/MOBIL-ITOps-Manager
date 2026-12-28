import 'enums.dart';

/// Denetim kaydındaki işlemler (`ck_audit_action`).
enum AuditAction implements LabeledEnum {
  create('CREATE', 'Eklendi'),
  update('UPDATE', 'Güncellendi'),
  statusChange('STATUS_CHANGE', 'Durum değiştirildi'),
  assign('ASSIGN', 'Zimmetlendi'),
  returned('RETURN', 'İade alındı'),
  delete('DELETE', 'Silindi'),
  loginSuccess('LOGIN_SUCCESS', 'Giriş yapıldı'),
  loginFailed('LOGIN_FAILED', 'Giriş başarısız'),
  roleChange('ROLE_CHANGE', 'Rol değiştirildi'),
  passwordReset('PASSWORD_RESET', 'Parola sıfırlandı'),
  deactivate('DEACTIVATE', 'Pasife alındı');

  const AuditAction(this.apiValue, this.label);

  @override
  final String apiValue;

  @override
  final String label;
}

/// Denetim kaydının bir satırı: `GET /audit-logs`. Salt okunurdur (FR-60, FR-61).
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actionName,
    required this.entityType,
    required this.createdAt,
    this.actorName,
    this.entityId,
    this.oldValues,
    this.newValues,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: (json['auditId'] as num).toInt(),
    actionName: json['action'] as String,
    entityType: json['entityType'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    actorName: json['actorName'] as String?,
    entityId: (json['entityId'] as num?)?.toInt(),
    oldValues: json['oldValues'] as Map<String, dynamic>?,
    newValues: json['newValues'] as Map<String, dynamic>?,
  );

  final int id;

  /// Backend'in gönderdiği ad. Bilinmeyen işlem hata değildir, ham adıyla gösterilir.
  final String actionName;

  /// Değişen tablonun adı; bilinmeyen tür de ham adıyla gösterilir.
  final String entityType;
  final DateTime createdAt;

  /// Oturum açmamış kişide ve zamanlanmış işlerde boştur.
  final String? actorName;
  final int? entityId;

  /// Anahtarlar kayıt türüne göre değişir; `core/audit_text.dart` Türkçeye çevirir.
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;

  AuditAction? get action {
    for (final action in AuditAction.values) {
      if (action.apiValue == actionName) return action;
    }
    return null;
  }
}
