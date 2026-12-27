import '../../../core/app_exception.dart';

// Zimmet formunun mesajları (docs/modules/assignments.md "Sunucudan gelen hatalar").

const damageRequired = 'Hasar açıklaması zorunludur';
const assetNotAssignable =
    'Bu cihaz artık zimmetlenemez; durumu değişmiş. Listeden yeniden seçin.';
const _assetNotTransferable = 'Bu cihaz şu anda devredilemez; durumu değişmiş.';

/// Cevabı gelmeyen istek kaydedilmiş olabilir.
const maybeSaved =
    'İşlem kaydedilmiş olabilir; yeniden denemeden önce zimmet listesini '
    'kontrol edin.';

typedef AssignmentConflict = ({
  String message,

  /// Cihazın durumu bu sırada değişmiş (AC-08).
  bool isAssetUnavailable,

  /// Zimmet kapanmış veya cihaz devredilemiyor: formda yapılacak iş kalmadı.
  bool closesForm,
});

/// Backend'in 409 mesajını ekrandaki karşılığına çevirir. Ham durum adı ("AVAILABLE") içeren mesajın
/// yerine mobilin cümlesi geçer; tanınmayan mesaj olduğu gibi gösterilir, form açık kalır.
AssignmentConflict assignmentConflictOf(
  AppException error, {
  required bool isAssign,
}) {
  final raw = error.message;
  final isAssetUnavailable = raw.contains('AVAILABLE');
  return (
    message: !isAssetUnavailable
        ? raw
        : isAssign
        ? assetNotAssignable
        : _assetNotTransferable,
    isAssetUnavailable: isAssetUnavailable,
    closesForm:
        !isAssign &&
        (isAssetUnavailable ||
            raw.contains('zaten iade edilmiş') ||
            raw.contains('devredilecek aktif zimmeti yok')),
  );
}
