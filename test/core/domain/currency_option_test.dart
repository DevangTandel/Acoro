import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/currency_option.dart';

void main() {
  test('guessFromLocaleName maps common regions', () {
    expect(CurrencyOption.guessFromLocaleName('en_IN'), 'INR');
    expect(CurrencyOption.guessFromLocaleName('en-GB'), 'GBP');
    expect(CurrencyOption.guessFromLocaleName('ja_JP'), 'JPY');
    expect(CurrencyOption.guessFromLocaleName('en'), 'USD');
  });

  test('supported list includes expanded codes', () {
    expect(CurrencyOption.byCode('AED'), isNotNull);
    expect(CurrencyOption.byCode('SGD'), isNotNull);
    expect(CurrencyOption.supported.length, greaterThanOrEqualTo(12));
  });
}
