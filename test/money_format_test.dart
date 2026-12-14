import 'package:flutter_test/flutter_test.dart';
import 'package:money_mama/money_format.dart';

void main() {
  test('reads amounts with commas and rounds to 2 decimals', () {
    expect(parseAmount(' 1,250.50 '), 1250.5);
    expect(parseAmount('12.349'), 12.35);
    expect(parseAmount('999,999,999.99'), maxAmount);
  });
  test('amounts under half a paisa become 0, so forms can refuse them', () {
    expect(parseAmount('0.001'), 0);
    expect(parseAmount('0.01'), 0.01);
  });
  test('returns null when it is not a number', () {
    for (final text in ['', 'abc', 'NaN', 'Infinity', '1e999']) {
      expect(parseAmount(text), isNull, reason: text);
    }
  });
}
