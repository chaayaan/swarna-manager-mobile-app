import 'package:intl/intl.dart';

import 'api_response.dart';
import 'weight.dart';

/// Money, date and weight formatting helpers.
class Fmt {
  Fmt._();

  static final NumberFormat _money = NumberFormat('#,##,##0.00', 'en');
  static final NumberFormat _int = NumberFormat('#,##,##0', 'en');
  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _dateShort = DateFormat('dd MMM');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _weekday = DateFormat('EEEE');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _month = DateFormat('yyyy-MM');

  /// "৳ 1,23,456.00"
  static String money(num? v) {
    final value = (v ?? 0).toDouble();
    final neg = value < 0;
    final s = _money.format(value.abs());
    return neg ? '-৳ $s' : '৳ $s';
  }

  /// "1,23,456.00" without the currency sign.
  static String amount(num? v) => _money.format((v ?? 0).toDouble());

  static String integer(num? v) => _int.format((v ?? 0).round());

  /// `YYYY-MM-DD` for the API.
  static String apiDate(DateTime d) => _apiDate.format(d);

  static String apiMonth(DateTime d) => _month.format(d);

  static String today() => _apiDate.format(DateTime.now());

  /// "05 Mar 2026" from a DateTime or a `YYYY-MM-DD[ HH:MM:SS]` string.
  static String date(dynamic v) {
    final d = v is DateTime ? v : J.date(v);
    return d == null ? '—' : _date.format(d);
  }

  static String dateShort(dynamic v) {
    final d = v is DateTime ? v : J.date(v);
    return d == null ? '—' : _dateShort.format(d);
  }

  static String dateTime(dynamic v) {
    final d = v is DateTime ? v : J.date(v);
    return d == null ? '—' : _dateTime.format(d);
  }

  static String weekday(dynamic v) {
    final d = v is DateTime ? v : J.date(v);
    return d == null ? '' : _weekday.format(d);
  }

  static String monthYear(DateTime d) => _monthYear.format(d);

  /// "2 Vori 3 Ana 4 Roti (25.432 g)" from grams.
  static String weight(double gram) => WeightMath.textFromGram(gram);

  static String gram(double gram) => '${gram.toStringAsFixed(3)} g';

  /// Parses user text to a number ("1,200.50" → 1200.5).
  static double parseNum(String? s) =>
      double.tryParse((s ?? '').replaceAll(',', '').trim()) ?? 0;

  /// Number to editable text (no trailing ".0").
  static String numText(num? v) {
    if (v == null || v == 0) return '';
    final d = v.toDouble();
    if (d == d.roundToDouble()) return d.toInt().toString();
    return d.toStringAsFixed(2);
  }

  static String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "item_names" can be long; keep it short in list tiles.
  static String ellipsis(String s, [int max = 60]) =>
      s.length <= max ? s : '${s.substring(0, max - 1)}…';
}
