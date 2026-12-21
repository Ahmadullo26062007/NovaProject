import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/money/money.dart';

void main() {
  const nb = '\u00A0';
  const uz = Locale('uz');
  const ru = Locale('ru');
  const en = Locale('en');

  group('MoneyFormat', () {
    test('UZS per locale, zero fraction hidden', () {
      final m = Money.parse('150000.00', 'UZS');
      expect(MoneyFormat.format(m, uz), '150${nb}000${nb}so‘m');
      expect(MoneyFormat.format(m, ru), '150${nb}000$nbсум');
      expect(MoneyFormat.format(m, en), 'UZS 150,000');
    });

    test('non-zero fraction is kept with locale separator', () {
      final m = Money.parse('1234567.5', 'UZS');
      expect(MoneyFormat.format(m, uz), '1${nb}234${nb}567,50${nb}so‘m');
      expect(MoneyFormat.format(m, en), 'UZS 1,234,567.50');
    });

    test('USD always shows cents; sign rules', () {
      expect(MoneyFormat.format(Money.parse('1500', 'USD'), en), r'$1,500.00');
      expect(MoneyFormat.format(Money.parse('-20.5', 'USD'), en), '${MoneyFormat.minus}\$20.50');
      expect(MoneyFormat.format(Money.parse('20', 'USD'), en, signed: true), r'+$20.00');
      expect(MoneyFormat.format(Money.zero('USD'), en, signed: true), r'$0.00');
    });

    test('small and huge numbers group correctly', () {
      expect(MoneyFormat.format(Money.parse('999', 'UZS'), en, symbol: false), '999');
      expect(MoneyFormat.format(Money.parse('1000', 'UZS'), en, symbol: false), '1,000');
      expect(MoneyFormat.format(Money.parse('92233720368547758.07', 'UZS'), en, symbol: false), '92,233,720,368,547,758.07');
    });
  });

  group('Money', () {
    test('exact decimal arithmetic (no float drift)', () {
      final sum = Money.parse('0.1', 'USD') + Money.parse('0.2', 'USD');
      expect(sum, Money.parse('0.3', 'USD'));
      expect(sum.toApi(), '0.30');
    });

    test('currency mismatch is rejected', () {
      expect(() => Money.parse('1', 'USD') + Money.parse('1', 'UZS'), throwsArgumentError);
    });
  });

  group('PercentFormat', () {
    test('basis points → one truncated decimal, locale separator, no sign', () {
      expect(PercentFormat.fromBp(2500, uz), '25\u00A0%');
      expect(PercentFormat.fromBp(-2496, uz), '24,9\u00A0%');
      expect(PercentFormat.fromBp(1240, en), '12.4%');
      expect(PercentFormat.fromBp(5, ru), '0\u00A0%');
    });
  });
}
