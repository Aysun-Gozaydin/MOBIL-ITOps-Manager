import 'dart:convert';

/// Form kuralları (docs/modules/auth.md "Hata yönetimi ve validasyon").
/// Kural sağlanıyorsa null, sağlanmıyorsa alanın altında gösterilecek mesaj döner (NFR-03).
abstract final class Validators {
  static const passwordMinLength = 8;

  /// BCrypt'in üst sınırı; backend de karakter değil bayt sayar (`PasswordPolicy`).
  static const passwordMaxBytes = 72;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  static String? email(String? value) {
    final missing = required(value, 'E-posta zorunludur');
    if (missing != null) return missing;
    return _email.hasMatch(value!.trim()) ? null : 'Geçerli bir e-posta girin';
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
