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
}
