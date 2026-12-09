/// Phone number check shared by karigars and helpers.
class Phone {
  const Phone._();

  /// Empty is fine. Otherwise 10 to 13 digits, optional leading +.
  static bool isValid(String value) {
    final text = value.replaceAll(RegExp(r'[\s-]'), '');
    if (text.isEmpty) return true;
    return RegExp(r'^\+?\d{10,13}$').hasMatch(text);
  }
}
