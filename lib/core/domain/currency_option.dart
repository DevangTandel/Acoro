import 'package:intl/intl.dart';

/// Supported ISO currency options shown in account forms and Settings.
class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.displayLabel,
  });

  final String code;
  final String displayLabel;

  static const String fallbackCode = 'USD';

  static const List<CurrencyOption> supported = [
    CurrencyOption(code: 'USD', displayLabel: r'USD ($)'),
    CurrencyOption(code: 'EUR', displayLabel: 'EUR (€)'),
    CurrencyOption(code: 'GBP', displayLabel: 'GBP (£)'),
    CurrencyOption(code: 'INR', displayLabel: 'INR (₹)'),
    CurrencyOption(code: 'CAD', displayLabel: r'CAD ($)'),
    CurrencyOption(code: 'AUD', displayLabel: r'AUD ($)'),
    CurrencyOption(code: 'JPY', displayLabel: 'JPY (¥)'),
    CurrencyOption(code: 'CHF', displayLabel: 'CHF (Fr)'),
    CurrencyOption(code: 'SGD', displayLabel: r'SGD ($)'),
    CurrencyOption(code: 'AED', displayLabel: 'AED (د.إ)'),
    CurrencyOption(code: 'NZD', displayLabel: r'NZD ($)'),
    CurrencyOption(code: 'HKD', displayLabel: r'HKD ($)'),
  ];

  static CurrencyOption? byCode(String code) {
    for (final opt in supported) {
      if (opt.code == code) return opt;
    }
    return null;
  }

  /// Best-effort currency from a BCP-47 / locale name (e.g. `en_IN` → INR).
  static String guessFromLocaleName(String localeName) {
    final upper = localeName.toUpperCase().replaceAll('-', '_');
    const regionToCurrency = <String, String>{
      'US': 'USD',
      'GB': 'GBP',
      'UK': 'GBP',
      'IN': 'INR',
      'EU': 'EUR',
      'DE': 'EUR',
      'FR': 'EUR',
      'ES': 'EUR',
      'IT': 'EUR',
      'NL': 'EUR',
      'IE': 'EUR',
      'CA': 'CAD',
      'AU': 'AUD',
      'JP': 'JPY',
      'CH': 'CHF',
      'SG': 'SGD',
      'AE': 'AED',
      'NZ': 'NZD',
      'HK': 'HKD',
    };
    for (final entry in regionToCurrency.entries) {
      if (upper.endsWith('_${entry.key}') || upper == entry.key) {
        return entry.value;
      }
    }
    return fallbackCode;
  }

  /// Symbol for [code], e.g. `₹` for `INR`.
  static String symbolFor(String code) {
    return NumberFormat.simpleCurrency(name: code).currencySymbol;
  }
}
