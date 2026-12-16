import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _number = NumberFormat.decimalPattern('id_ID');

/// Format angka menjadi Rupiah, contoh: 285000 → "Rp 285.000".
String rupiah(num value) => _rupiah.format(value);

String number(num value) => _number.format(value);

DateTime? parseDate(String? iso) => iso == null ? null : DateTime.tryParse(iso)?.toLocal();

/// "07 Nov 2026, 14:30"
String dateTime(DateTime? date) => date == null ? '-' : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);

/// "07 Nov 2026"
String dateOnly(DateTime? date) => date == null ? '-' : DateFormat('dd MMM yyyy', 'id_ID').format(date);

String initials(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
}
