import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class AppColors {
  static const background = Color(0xFFF7F8FA);
  static const surface = Colors.white;
  static const primary = Color(0xFF2F6B4F); // soft green
  static const primarySoft = Color(0xFFE8F2EC);
  static const income = Color(0xFF2E7D5B);
  static const incomeBg = Color(0xFFEAF6F0);
  static const expense = Color(0xFFD9655B);
  static const expenseBg = Color(0xFFFBEAE8);
  static const text = Color(0xFF1F2937);
  static const textMuted = Color(0xFF6B7280);
  static const border = Color(0xFFEAECEF);
}

class Format {
  static final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  static final _compact =
      NumberFormat.compactCurrency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  static String rupiah(num value) => _currency.format(value);
  static String rupiahCompact(num value) => _compact.format(value);

  static String date(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
  static String dateShort(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);
  static String monthYear(DateTime d) =>
      DateFormat('MMMM yyyy', 'id_ID').format(d);
  static String dayDate(DateTime d) =>
      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(d);
  static String iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static DateTime parseIso(String s) => DateTime.parse(s);
}
