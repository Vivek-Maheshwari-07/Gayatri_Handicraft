/// Reading and showing hours: 8, 8.5, 7.25.
class Hours {
  const Hours._();

  /// "8", "8.5", "7.25". Empty text counts as 0. Returns null for anything that
  /// is not a number of hours (negative, letters, more than 2 decimals).
  static double? parse(String text) {
    final cleaned = text.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return 0;
    if (!RegExp(r'^\d{1,3}(\.\d{1,2})?$').hasMatch(cleaned)) return null;
    return double.parse(cleaned);
  }

  /// 8 -> "8", 8.5 -> "8.5", 7.25 -> "7.25".
  static String format(double hours) {
    final fixed = hours.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
