import 'package:intl/intl.dart';

/// Dates are stored as `yyyy-MM-dd` text and handled as local calendar dates
/// (time of day is always midnight).
class Dates {
  const Dates._();

  static final DateFormat _db = DateFormat('yyyy-MM-dd');
  static final DateFormat _show = DateFormat('dd MMM yyyy');

  static String toDb(DateTime date) => _db.format(date);

  static DateTime fromDb(String text) {
    final d = DateTime.parse(text);
    return DateTime(d.year, d.month, d.day);
  }

  /// "09 Dec 2026"
  static String display(DateTime date) => _show.format(date);

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}
