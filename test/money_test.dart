import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/core/money.dart';

void main() {
  group('Money.parse', () {
    test('whole rupees, commas and rupee sign', () {
      expect(Money.parse('100'), 10000);
      expect(Money.parse('1,200'), 120000);
      expect(Money.parse('₹ 500'), 50000);
    });

    test('paise', () {
      expect(Money.parse('99.5'), 9950);
      expect(Money.parse('12.05'), 1205);
      expect(Money.parse('7.'), 700);
    });

    test('rejects empty and invalid text', () {
      expect(Money.parse(''), isNull);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('-5'), isNull);
      expect(Money.parse('1.234'), isNull);
    });
  });

  group('Money.format', () {
    test('drops zero paise and uses Indian grouping', () {
      expect(Money.format(10000), '₹100');
      expect(Money.format(150000000), '₹15,00,000');
    });

    test('keeps paise when present', () {
      expect(Money.format(150050), '₹1,500.50');
    });

    test('zero and negative', () {
      expect(Money.format(0), '₹0');
      expect(Money.format(-50000), '-₹500');
    });
  });
}
