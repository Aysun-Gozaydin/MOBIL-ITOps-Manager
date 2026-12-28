import '../../../core/app_exception.dart';

/// 409 penceresinin metni. Son yönetici mesajında backend ham rol adı yazar ("ADMIN"); mobil kendi
/// cümlesini kullanır (docs/modules/user-role-management.md "Hata yönetimi ve validasyon").
String userConflictMessage(AppException error) =>
    error.message.contains('son aktif ADMIN')
    ? 'Sistemde en az bir aktif yönetici kalmalı'
    : error.message;
