import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/widgets/nova_input.dart';

TextEditingValue _type(TextInputFormatter f, String text, [String old = '']) =>
    f.formatEditUpdate(TextEditingValue(text: old), TextEditingValue(text: text));

void main() {
  const nb = '\u00A0';

  test('amount groups thousands and normalises the decimal separator', () {
    final f = AmountInputFormatter();
    expect(_type(f, '150000').text, '150${nb}000');
    expect(_type(f, '1500.5').text, '1${nb}500,5');
    expect(_type(f, '007').text, '7');
    expect(AmountInputFormatter.toApi('150${nb}000,50'), '150000.50');
    expect(AmountInputFormatter.toApi(''), isNull);
  });

  test('amount rejects a third decimal and letters', () {
    final f = AmountInputFormatter();
    expect(_type(f, '1,234', '1,23').text, '1,23');
    expect(_type(f, '12a', '12').text, '12');
  });

  test('Uzbek phone mask', () {
    final f = UzPhoneInputFormatter();
    expect(_type(f, '901234567').text, '+998 90 123 45 67');
    expect(_type(f, '+998901234567').text, '+998 90 123 45 67');
    expect(_type(f, '+99890').text, '+998 90');
    expect(_type(f, '+7999').text, '+7999');
  });
}
