import 'dart:convert';
import 'dart:io';

/// Form kuralları (docs/modules/ altındaki "Hata yönetimi ve validasyon" bölümleri).
/// Kural sağlanıyorsa null, sağlanmıyorsa alanın altında gösterilecek mesaj döner (NFR-03).
abstract final class Validators {
  static const passwordMinLength = 8;

  /// BCrypt'in üst sınırı; backend de karakter değil bayt sayar (`PasswordPolicy`).
  static const passwordMaxBytes = 72;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  static String? maxLength(String? value, int max, String message) =>
      (value?.trim().length ?? 0) > max ? message : null;

  static const invalidNumber = 'Geçerli bir sayı girin';

  /// Java `int` sınırı; üstü backend'de okunamaz.
  static const _maxInt = 2147483647;

  static final _number = RegExp(r'^-?\d+(\.\d+)?$');

  /// Ondalık ayırıcı virgül veya nokta olabilir. Sayı değilse null.
  static num? parseNumber(String? value) {
    final text = (value ?? '').trim().replaceAll(',', '.');
    return _number.hasMatch(text) ? num.parse(text) : null;
  }

  static String? positiveInteger(String? value, String message) {
    if (value == null || value.trim().isEmpty) return null;
    final number = parseNumber(value);
    if (number is! int || number > _maxInt) return invalidNumber;
    return number > 0 ? null : message;
  }

  /// Yazılan basamaklar sayılır: binlik ayırıcı sanılan "12.500" 12,5 olarak kaydedilmez, reddedilir.
  static String? decimal(
    String? value, {
    required num min,
    required String minMessage,
    required int integerDigits,
    required int fractionDigits,
    required String digitsMessage,
  }) {
    if (value == null || value.trim().isEmpty) return null;
    final number = parseNumber(value);
    if (number == null) return invalidNumber;
    if (number < min) return minMessage;
    final parts = value.trim().replaceAll(',', '.').split('.');
    final integer = parts.first.replaceFirst(RegExp('^0+'), '');
    final fraction = parts.length == 1 ? '' : parts.last;
    return integer.length > integerDigits || fraction.length > fractionDigits
        ? digitsMessage
        : null;
  }

  /// Backend'in deseni "abc" gibi değerleri de geçirir, veritabanı sonra reddeder;
  /// burada gerçek bir IPv4 veya IPv6 adresi istenir.
  static String? ipAddress(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    return RegExp(r'^[0-9a-fA-F:.]+$').hasMatch(text) &&
            InternetAddress.tryParse(text) != null
        ? null
        : 'Geçersiz IP adresi';
  }

  static final _mac = RegExp(r'^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$');

  static String? macAddress(String? value) {
    final text = (value ?? '').trim();
    return text.isEmpty || _mac.hasMatch(text) ? null : 'Geçersiz MAC adresi';
  }

  /// Garanti tarihleri birlikte girilir; bitiş başlangıçtan önce olamaz.
  static String? warranty(DateTime? start, DateTime? end) {
    if ((start == null) != (end == null)) {
      return 'Garanti başlangıç ve bitiş tarihi birlikte girilmeli veya '
          'ikisi de boş bırakılmalı';
    }
    return start != null && end!.isBefore(start)
        ? 'Garanti bitiş tarihi başlangıç tarihinden önce olamaz'
        : null;
  }

  static String? email(String? value) {
    final missing = required(value, 'E-posta zorunludur');
    if (missing != null) return missing;
    return _email.hasMatch(value!.trim()) ? null : 'Geçerli bir e-posta girin';
  }

  static final _phoneCharacters = RegExp(r'^[\d\s+()-]+$');

  /// Boş bırakılabilir. Backend yalnızca uzunluğa bakar; biçim kuralı mobildedir (FR-53).
  static String? phone(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final tooLong = maxLength(text, 30, 'Telefon en fazla 30 karakter');
    if (tooLong != null) return tooLong;
    final digits = text.replaceAll(RegExp(r'\D'), '').length;
    return _phoneCharacters.hasMatch(text) && digits >= 7
        ? null
        : 'Geçerli bir telefon numarası girin';
  }

  /// Yeni belirlenen parola (kayıt ve parola değiştirme).
  static String? newPassword(String? value) {
    final password = value ?? '';
    if (password.length < passwordMinLength) {
      return 'Parola en az $passwordMinLength karakter olmalıdır';
    }
    if (utf8.encode(password).length > passwordMaxBytes) {
      return 'Parola çok uzun';
    }
    if (password.trim().isEmpty) return 'Parola yalnızca boşluktan oluşamaz';
    return null;
  }

  static String? repeatedPassword(String? value, String password) =>
      value == password ? null : 'Parolalar eşleşmiyor';
}
