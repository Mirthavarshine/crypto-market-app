import 'package:crypto_market_app/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('price uses more decimals for cheaper coins', () {
    expect(Formatters.price(97412.5), '\$97,412.50');
    expect(Formatters.price(68.79), '\$68.79');
    expect(Formatters.price(2.4135), '\$2.4135');
    expect(Formatters.price(0.39214), '\$0.39214');
    expect(Formatters.price(0.0000123456), '\$0.00001235');
  });

  test('percent has explicit sign', () {
    expect(Formatters.percent(2.844), '+2.84%');
    expect(Formatters.percent(-3.42), '-3.42%');
  });

  test('compact volume', () {
    expect(Formatters.compactUsd(96.4e9), '\$96.40B');
    expect(Formatters.compact(4.82e6), '4.82M');
    expect(Formatters.compact(950), '950');
  });
}
