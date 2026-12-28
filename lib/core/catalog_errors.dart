import 'app_exception.dart';

// Kategori ve departman formlarının sunucu hataları
// (docs/modules/administration.md "Hata yönetimi ve validasyon").

/// Aynı adı bu sırada başkası eklemişse ad alanının altındaki yazı (AC-17).
String? nameConflictOf(AppException? error) =>
    error?.type == AppErrorType.conflict && error!.message.contains('isimde')
    ? error.message
    : null;

/// Bir alanın altında gösterilmeyen hata; yoksa null.
String? catalogFormError(AppException? error, {required bool isNew}) {
  if (error == null ||
      error.type == AppErrorType.sessionExpired ||
      error.fieldErrors.isNotEmpty ||
      nameConflictOf(error) != null) {
    return null;
  }
  final mayBeSaved =
      error.type == AppErrorType.network || error.type == AppErrorType.server;
  return isNew && mayBeSaved
      ? '${error.message} Kayıt oluşmuş olabilir; yeniden göndermeden önce '
            'listeyi kontrol edin.'
      : error.message;
}
