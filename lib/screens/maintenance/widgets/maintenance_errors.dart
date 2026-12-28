import '../../../core/app_exception.dart';

// Bakım formunun sunucu hataları (docs/modules/maintenance.md "Hata yönetimi ve validasyon").

/// Sorumlu bu sırada pasife alınmışsa alanın altındaki yazı. Backend metni ham rol adı içerir
/// ("IT_STAFF"); mobil kendi cümlesini yazar.
String? assigneeErrorOf(AppException? error) =>
    error?.type == AppErrorType.validation &&
        error!.message.contains('IT_STAFF')
    ? 'Bu kişiye artık bakım atanamıyor. Başka birini seçin.'
    : null;

/// Alanın altında veya pencerede gösterilmeyen hata; yoksa null.
String? maintenanceFormError(AppException? error, {required bool isPlan}) {
  if (error == null ||
      error.type == AppErrorType.sessionExpired ||
      error.type == AppErrorType.conflict ||
      error.fieldErrors.isNotEmpty ||
      assigneeErrorOf(error) != null) {
    return null;
  }
  // Cevabı gelmeyen plan kaydedilmiş olabilir; ikinci gönderim ikinci kaydı açar.
  return isPlan && error.type == AppErrorType.network
      ? '${error.message} Bakım oluşmuş olabilir; yeniden göndermeden önce '
            'listeyi kontrol edin.'
      : error.message;
}
