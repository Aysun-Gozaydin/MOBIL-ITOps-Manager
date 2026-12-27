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

  test('T15 telefon kuralı (FR-53, NFR-03)', () {
    for (final good in [
      null,
      '',
      '   ',
      '1234567',
      ' 0555 000 00 00 ',
      '+90 (555) 000-00-00',
      '0' * 30,
    ]) {
      expect(Validators.phone(good), isNull, reason: '$good');
    }
    for (final bad in ['123456', '0555 abc 00 00', '0555.000.00.00', '+()-']) {
      expect(
        Validators.phone(bad),
        'Geçerli bir telefon numarası girin',
        reason: bad,
      );
    }
    expect(Validators.phone('0' * 31), 'Telefon en fazla 30 karakter');
  });
}
