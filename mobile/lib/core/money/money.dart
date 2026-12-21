import 'dart:ui';

import 'package:decimal/decimal.dart';

/// An amount of money. Never a double: the API sends decimal strings ("150000.50") and
/// they stay [Decimal] all the way to the screen (docs/ADR — money rules).
class Money implements Comparable<Money> {
  Money(this.amount, this.currency);

  factory Money.parse(String amount, String currency) => Money(Decimal.parse(amount), currency);

  factory Money.zero(String currency) => Money(Decimal.zero, currency);

  final Decimal amount;
  final String currency;

  static const _scale = {'UZS': 2, 'USD': 2, 'EUR': 2, 'RUB': 2};

  int get scale => _scale[currency] ?? 2;

  bool get isNegative => amount < Decimal.zero;

  bool get isZero => amount == Decimal.zero;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(amount + other.amount, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(amount - other.amount, currency);
  }

  Money abs() => Money(amount.abs(), currency);

  /// Value for the API: a decimal string, never a JSON number.
  String toApi() => amount.toStringAsFixed(scale);

  void _assertSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Currency mismatch: $currency vs ${other.currency}');
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return amount.compareTo(other.amount);
  }

  @override
  bool operator ==(Object other) => other is Money && other.currency == currency && other.amount == amount;

  @override
  int get hashCode => Object.hash(amount, currency);

  @override
  String toString() => '${toApi()} $currency';
}

/// Locale-aware formatting (docs/DESIGN_SYSTEM.md §7):
///   uz → "150 000 so‘m", ru → "150 000 сум", en → "UZS 150,000".
/// UZS hides a zero fraction; other currencies always show it.
abstract final class MoneyFormat {
  static const _nbsp = '\u00A0';
  static const minus = '\u2212';

  static String format(Money money, Locale locale, {bool signed = false, bool symbol = true}) {
    final lang = locale.languageCode;
    final english = lang == 'en';
    final group = english ? ',' : _nbsp;
    final decimalSeparator = english ? '.' : ',';

    final fixed = money.amount.abs().toStringAsFixed(money.scale);
    final parts = fixed.split('.');
    var number = _group(parts[0], group);
    final fraction = parts.length > 1 ? parts[1] : '';
    final hideFraction = money.currency == 'UZS' && RegExp(r'^0*$').hasMatch(fraction);
    if (fraction.isNotEmpty && !hideFraction) {
      number = '$number$decimalSeparator$fraction';
    }

    final sign = money.isNegative ? minus : (signed && !money.isZero ? '+' : '');
    if (!symbol) return '$sign$number';

    final unit = _unit(money.currency, lang);
    return switch (unit) {
      _Unit(prefix: final p?) => '$sign$p$number',
      _Unit(suffix: final s?) => '$sign$number$_nbsp$s',
      _ => '$sign$number',
    };
  }

  static String _group(String digits, String separator) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static _Unit _unit(String currency, String lang) {
    return switch ((currency, lang)) {
      ('UZS', 'uz') => const _Unit(suffix: 'so‘m'),
      ('UZS', 'ru') => const _Unit(suffix: 'сум'),
      ('UZS', _) => const _Unit(prefix: 'UZS '),
      ('USD', 'en') => const _Unit(prefix: r'$'),
      ('USD', _) => const _Unit(suffix: r'$'),
      ('EUR', 'en') => const _Unit(prefix: '€'),
      ('EUR', _) => const _Unit(suffix: '€'),
      ('RUB', _) => const _Unit(suffix: '₽'),
      _ => _Unit(suffix: currency),
    };
  }
}

class _Unit {
  const _Unit({this.prefix, this.suffix});

  final String? prefix;
  final String? suffix;
}

/// Percentages arrive as integers (basis points), never doubles.
abstract final class PercentFormat {
  /// 2500 → "25 %", 1240 → "12,4 %" (uz/ru), "12.4%" (en). One decimal, truncated; sign dropped.
  static String fromBp(int bp, Locale locale) {
    final abs = bp.abs();
    final whole = abs ~/ 100;
    final tenth = (abs % 100) ~/ 10;
    final english = locale.languageCode == 'en';
    final number = tenth == 0 ? '$whole' : '$whole${english ? '.' : ','}$tenth';
    return english ? '$number%' : '$number\u00A0%';
  }
}
