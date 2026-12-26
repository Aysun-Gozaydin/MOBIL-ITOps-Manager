import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// Ekrandaki bütün tarih ve para metinleri buradan geçer (docs/03, NFR-04).

/// Türkçe tarih verisini yükler. `main` içinde, ilk ekrandan önce çağrılır; testlerde de gerekir.
Future<void> initializeFormatters() => initializeDateFormatting('tr');

/// 16.12.2026
String formatDate(DateTime date) =>
    DateFormat('dd.MM.yyyy', 'tr').format(date.toLocal());

/// 26 Aralık 2026 Cumartesi
String formatLongDate(DateTime date) =>
    DateFormat('d MMMM y EEEE', 'tr').format(date.toLocal());

/// 16.12.2026 14:30. Backend zamanı UTC gönderir, telefonun saatine çevrilir.
String formatDateTime(DateTime time) =>
    DateFormat('dd.MM.yyyy HH:mm', 'tr').format(time.toLocal());

/// "45 dakika", "3 saat 5 dakika", "2 gün 3 saat". En çok iki birim yazılır.
String formatMinutes(int minutes) {
  if (minutes < 1) return '1 dakikadan az';
  final days = minutes ~/ (24 * 60);
  final hours = minutes ~/ 60 % 24;
  final rest = minutes % 60;
  final parts = [
    if (days > 0) '$days gün',
    if (hours > 0) '$hours saat',
    if (days == 0 && rest > 0) '$rest dakika',
  ];
  return parts.join(' ');
}

/// 12.500,00 ₺
String formatMoney(num amount) => NumberFormat.currency(
  locale: 'tr',
  symbol: '₺',
  customPattern: '#,##0.00 ¤',
).format(amount);

/// Düzenlenebilir sayı metni: 23,8 veya 27 (binlik ayırıcı ve gereksiz ",0" yok).
String formatNumber(num value) =>
    (value % 1 == 0 ? '${value.toInt()}' : '$value').replaceAll('.', ',');

/// Backend'in beklediği tarih biçimi: 2026-12-16. Ekranda gösterilmez.
String formatApiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
