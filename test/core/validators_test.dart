import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/validators.dart';

void main() {
  test('T11 e-posta kuralları (FR-02)', () {
    expect(Validators.email(null), 'E-posta zorunludur');
    expect(Validators.email('  '), 'E-posta zorunludur');
    for (final bad in ['a', 'a@b', '@b.c', 'a b@c.d', 'a@@b.c']) {
      expect(Validators.email(bad), 'Geçerli bir e-posta girin', reason: bad);
    }
    expect(Validators.email(' ad.soyad@itops.local '), isNull);
  });

  test('T11 yeni parola kuralları backend ile aynı (FR-02, FR-05)', () {
    expect(Validators.newPassword(null), contains('en az 8'));
    expect(Validators.newPassword('1234567'), contains('en az 8'));
    expect(Validators.newPassword('12345678'), isNull);
    expect(Validators.newPassword('        '), contains('boşluktan'));
    expect(Validators.newPassword('a' * 72), isNull);
    expect(Validators.newPassword('a' * 73), 'Parola çok uzun');
    // Türkçe harf 2 bayt: 36 karakter sınırda, 37 karakter fazla.
    expect(Validators.newPassword('ş' * 36), isNull);
    expect(Validators.newPassword('ş' * 37), 'Parola çok uzun');
  });

  test('T11 parola tekrarı (FR-02, FR-05)', () {
    expect(Validators.repeatedPassword('a', 'b'), 'Parolalar eşleşmiyor');
    expect(Validators.repeatedPassword('a', 'a'), isNull);
  });
}
