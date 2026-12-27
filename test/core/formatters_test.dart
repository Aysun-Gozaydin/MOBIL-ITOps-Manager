import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/formatters.dart';

void main() {
  setUpAll(initializeFormatters);

  test('T07 tarih ve saat Türkçe biçimdedir (FR-16)', () {
    final time = DateTime(2026, 12, 6, 9, 5);
    expect(formatDate(time), '06.12.2026');
    expect(formatDateTime(time), '06.12.2026 09:05');
  });

  test('T07 backend\'in UTC zamanı telefonun saatine çevrilir (FR-16)', () {
    final local = DateTime(2026, 12, 16, 14, 30);
    expect(formatDateTime(local.toUtc()), '16.12.2026 14:30');
  });

  test('T07 para: binlik nokta, ondalık virgül, iki basamak (FR-16)', () {
    expect(formatMoney(12500), '12.500,00 ₺');
    expect(formatMoney(38500.5), '38.500,50 ₺');
    expect(formatMoney(0), '0,00 ₺');
    expect(formatMoney(9999999999.99), '9.999.999.999,99 ₺');
  });

  test('T07 backend tarihi (FR-17)', () {
    expect(formatApiDate(DateTime(2026, 1, 5)), '2026-01-05');
  });

  group('T24 göreli zaman (FR-41, NFR-04)', () {
    // Pazar, telefonun yerel saatiyle.
    final sunday = DateTime(2026, 12, 27, 14);

    /// Sunucudan geldiği gibi UTC verilir; sonuç yerel saatle yazılmalıdır.
    void check(DateTime time, DateTime now, String text, DateGroup group) {
      expect(formatRelativeTime(time.toUtc(), now), text);
      expect(DateGroup.of(time.toUtc(), now), group);
    }

    test('dakika, saat, dün, bu hafta, daha eski', () {
      for (final (time, text, group) in [
        (DateTime(2026, 12, 27, 13, 59, 30), 'Az önce', DateGroup.today),
        (DateTime(2026, 12, 27, 13, 59), '1 dakika önce', DateGroup.today),
        (DateTime(2026, 12, 27, 13, 1), '59 dakika önce', DateGroup.today),
        (DateTime(2026, 12, 27, 13), '1 saat önce', DateGroup.today),
        (DateTime(2026, 12, 27), '14 saat önce', DateGroup.today),
        (DateTime(2026, 12, 26, 23, 59), 'Dün 23:59', DateGroup.yesterday),
        (DateTime(2026, 12, 26, 14, 5), 'Dün 14:05', DateGroup.yesterday),
        (DateTime(2026, 12, 25, 9), 'Cuma 09:00', DateGroup.thisWeek),
        (DateTime(2026, 12, 21), 'Pazartesi 00:00', DateGroup.thisWeek),
        (DateTime(2026, 12, 20, 23, 59), '20.12.2026 23:59', DateGroup.older),
      ]) {
        check(time, sunday, text, group);
      }
    });

    test(
      'gece yarısından sonra son bir saat dakikayla yazılır, bölüm dündür',
      () {
        final now = DateTime(2026, 12, 27, 0, 10);
        check(
          DateTime(2026, 12, 26, 23, 50),
          now,
          '20 dakika önce',
          DateGroup.yesterday,
        );
        check(
          DateTime(2026, 12, 26, 23),
          now,
          'Dün 23:00',
          DateGroup.yesterday,
        );
      },
    );

    test('pazartesi günü önceki hafta "Bu hafta" sayılmaz', () {
      final monday = DateTime(2026, 12, 28, 10);
      check(
        DateTime(2026, 12, 27, 9),
        monday,
        'Dün 09:00',
        DateGroup.yesterday,
      );
      check(
        DateTime(2026, 12, 26, 9),
        monday,
        '26.12.2026 09:00',
        DateGroup.older,
      );
    });

    test('yıl başında hafta bölünmez; gelecekteki zaman "Az önce"', () {
      final newYear = DateTime(2027, 1, 1, 10);
      check(
        DateTime(2026, 12, 30, 8),
        newYear,
        'Çarşamba 08:00',
        DateGroup.thisWeek,
      );
      check(DateTime(2027, 1, 1, 10, 5), newYear, 'Az önce', DateGroup.today);
    });

    test('yaz saatine geçilen günün ertesi yine "Dün" ayrımını bozmaz', () {
      // Saatin ileri alındığı gün, yaz saati kullanan yerlerde 23 saattir.
      final now = DateTime(2027, 3, 29, 0, 30);
      check(DateTime(2027, 3, 28), now, 'Dün 00:00', DateGroup.yesterday);
    });
  });
}
