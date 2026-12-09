import 'package:flutter_test/flutter_test.dart';
import 'package:purse_manager/core/hours.dart';

void main() {
  group('Hours.parse', () {
    test('plain and decimal hours', () {
      expect(Hours.parse('8'), 8);
      expect(Hours.parse('8.5'), 8.5);
      expect(Hours.parse(' 7.25 '), 7.25);
      expect(Hours.parse('7,5'), 7.5);
    });

    test('empty counts as zero', () {
      expect(Hours.parse(''), 0);
      expect(Hours.parse('   '), 0);
    });

    test('rejects nonsense', () {
      expect(Hours.parse('abc'), isNull);
      expect(Hours.parse('-1'), isNull);
      expect(Hours.parse('8.555'), isNull);
      expect(Hours.parse('8:30'), isNull);
      expect(Hours.parse('1000'), isNull);
    });
  });

  group('Hours.format', () {
    test('drops useless zeros', () {
      expect(Hours.format(8), '8');
      expect(Hours.format(8.5), '8.5');
      expect(Hours.format(7.25), '7.25');
      expect(Hours.format(10), '10');
      expect(Hours.format(100), '100');
      expect(Hours.format(0), '0');
    });
  });
}
