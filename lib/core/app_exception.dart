// Uygulamadaki tek hata sınıfı (docs/03 "Hataların ele alınması").
// Ekranlar Dio'yu veya HTTP kodlarını bilmez; yalnızca AppException.type'a bakar.
// Kullanıcıya gösterilen bütün hata metinleri bu dosyada, tek yerde durur (NFR-04).

/// Hata türleri. Her birinin ekrandaki davranışı docs/03'teki tabloda yazar.
enum AppErrorType {
  network,
  validation,
  unauthorized,
  sessionExpired,
  mustChangePassword,
  forbidden,
  notFound,
  conflict,
  server,
}

/// Kullanıcıya gösterilen sabit metinler.
abstract final class AppErrorMessages {
  static const network =
      'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin.';
  static const validation = 'Girilen bilgileri kontrol edin.';
  static const unauthorized = 'E-posta veya parola hatalı.';
  static const sessionExpired =
      'Oturumunuzun süresi doldu, lütfen tekrar giriş yapın.';
  static const mustChangePassword =
      'Devam etmeden önce parolanızı değiştirmelisiniz';
  static const forbidden = 'Bu işlem için yetkiniz yok.';
  static const notFound = 'Kayıt bulunamadı veya kaldırılmış.';
  static const conflict =
      'İşlem mevcut kayıtla çakışıyor. Sayfayı yenileyip tekrar deneyin.';
  static const server =
      'Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin.';
}

class AppException implements Exception {
  const AppException(
    this.type,
    this.message, {
    this.fieldErrors = const {},
    this.statusCode,
  });

  /// İnternet yok, sunucu kapalı veya zaman aşımı. Token silinmez.
  const AppException.network()
    : this(AppErrorType.network, AppErrorMessages.network);

  /// 5xx, okunamayan cevap veya beklenmeyen her durum. Teknik ayrıntı gösterilmez.
  const AppException.server({int? statusCode})
    : this(
        AppErrorType.server,
        AppErrorMessages.server,
        statusCode: statusCode,
      );

  /// Backend'in hata cevabını (ErrorResponse: status, message, fieldErrors...) çevirir.
  /// [path] isteğin yoludur; 401'in giriş isteğinden mi geldiğini ayırmak için gerekir.
  factory AppException.fromResponse({
    required int? statusCode,
    required Object? data,
    required String path,
  }) {
    final body = data is Map ? data : const {};
    final backendMessage = body['message'] is String
        ? (body['message'] as String).trim()
        : '';
    String or(String fallback) =>
        backendMessage.isEmpty ? fallback : backendMessage;

    switch (statusCode) {
      case 400:
        return AppException(
          AppErrorType.validation,
          or(AppErrorMessages.validation),
          fieldErrors: _readFieldErrors(body['fieldErrors']),
          statusCode: 400,
        );
      case 401:
        // Backend hatalı giriş için de 401 döner: bu bir oturum sonu değildir.
        if (_isLoginPath(path)) {
          return AppException(
            AppErrorType.unauthorized,
            or(AppErrorMessages.unauthorized),
            statusCode: 401,
          );
        }
        return const AppException(
          AppErrorType.sessionExpired,
          AppErrorMessages.sessionExpired,
          statusCode: 401,
        );
      case 403:
        if (backendMessage.startsWith(AppErrorMessages.mustChangePassword)) {
          return const AppException(
            AppErrorType.mustChangePassword,
            AppErrorMessages.mustChangePassword,
            statusCode: 403,
          );
        }
        return const AppException(
          AppErrorType.forbidden,
          AppErrorMessages.forbidden,
          statusCode: 403,
        );
      case 404:
        return const AppException(
          AppErrorType.notFound,
          AppErrorMessages.notFound,
          statusCode: 404,
        );
      case 409:
        return AppException(
          AppErrorType.conflict,
          or(AppErrorMessages.conflict),
          statusCode: 409,
        );
      default:
        return AppException.server(statusCode: statusCode);
    }
  }

  final AppErrorType type;

  /// Ekranda gösterilebilir Türkçe mesaj.
  final String message;

  /// Yalnızca 400'de: alan adı → hata mesajı (form alanının altında gösterilir, NFR-03).
  final Map<String, String> fieldErrors;

  final int? statusCode;

  static bool _isLoginPath(String path) =>
      Uri.tryParse(path)?.path.endsWith('/auth/login') ?? false;

  static Map<String, String> _readFieldErrors(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is String)
          entry.key as String: entry.value as String,
    };
  }

  @override
  String toString() => 'AppException($type, $statusCode)';
}
