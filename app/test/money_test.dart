import 'package:flutter_test/flutter_test.dart';
import 'package:snapspend/core/money.dart';

const nbsp = ' ';

void main() {
  group('formatAmount', () {
    test('groups UZS by thousands without decimals', () {
      expect(formatAmount(428000000, 'UZS'), '4${nbsp}280${nbsp}000');
      expect(formatAmount(4500000, 'UZS'), '45${nbsp}000');
      expect(formatAmount(50000, 'UZS'), '500');
    });

    test('keeps tiyin when there are some', () {
      expect(formatAmount(4500050, 'UZS'), '45${nbsp}000.50');
    });

    test('USD always shows cents', () {
      expect(formatAmount(1250, 'USD'), '12.50');
      expect(formatMoney(1250, 'USD'), '\$12.50');
    });
  });

  group('parseAmount', () {
    test('reads what people type', () {
      expect(parseAmount('45 000'), 4500000);
      expect(parseAmount('45000'), 4500000);
      expect(parseAmount('12.5'), 1250);
      expect(parseAmount('12,50'), 1250); // decimal comma
      expect(parseAmount('1,200,000'), 120000000); // thousands commas
      expect(parseAmount('45${nbsp}000'), 4500000);
    });

    test('rejects empty, zero and junk', () {
      expect(parseAmount(''), isNull);
      expect(parseAmount('0'), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount('-5'), isNull);
    });

    test('round-trips with amountInputText', () {
      for (final minor in [4500000, 1250, 100, 24850000]) {
        expect(parseAmount(amountInputText(minor, 'UZS')), minor);
      }
    });
  });
}
