import 'package:daily_income_tracker/app/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('taka', () {
    test('groups thousands and keeps two decimals', () {
      expect(taka(35731), '৳ 35,731.00');
      expect(taka(1234567.891), '৳ 1,234,567.89');
    });

    test('drops the decimals when asked', () {
      expect(taka(79500, decimals: false), '৳ 79,500');
    });

    test('puts the sign before the taka symbol', () {
      expect(taka(-2000), '-৳ 2,000.00');
      expect(taka(500, plus: true), '+৳ 500.00');
    });

    test('never shows a sign on an amount that rounds to zero', () {
      expect(taka(0, plus: true), '৳ 0.00');
      expect(taka(-0.001), '৳ 0.00');
      expect(taka(-0.4, decimals: false), '৳ 0');
    });
  });

  group('plainAmount', () {
    test('has no symbol and no decimals by default', () {
      expect(plainAmount(12700), '12,700');
      expect(plainAmount(-275), '-275');
    });
  });
}
