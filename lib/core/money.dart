import 'package:intl/intl.dart';

/// Money is stored as an integer number of paise (1 rupee = 100 paise) so
/// that sums never suffer from floating point errors.
class Money {
  const Money._();

  static final NumberFormat _whole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final NumberFormat _fraction = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// 150000 -> "₹1,500", 150050 -> "₹1,500.50". Negative values keep a minus.
  static String format(int paise) {
    final rupees = paise / 100;
    return paise % 100 == 0 ? _whole.format(rupees) : _fraction.format(rupees);
  }

  /// Plain text for an input field: 10000 -> "100", 9950 -> "99.50".
  static String toInput(int paise) {
    if (paise % 100 == 0) return '${paise ~/ 100}';
    return '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';
  }

  /// Parses text typed by the owner ("1,200", "99.5", "₹ 500") to paise.
  /// Returns null if the text is empty or not a number.
  static int? parse(String text) {
    final cleaned = text.replaceAll(RegExp(r'[₹,\s]'), '');
    if (cleaned.isEmpty) return null;
    if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final rupees = int.parse(parts[0]);
    var paise = 0;
    if (parts.length == 2 && parts[1].isNotEmpty) {
      paise = int.parse(parts[1].padRight(2, '0'));
    }
    return rupees * 100 + paise;
  }
}
