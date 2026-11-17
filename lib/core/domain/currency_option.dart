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
  ];

  static CurrencyOption? byCode(String code) {
    for (final opt in supported) {
      if (opt.code == code) return opt;
    }
    return null;
  }

  /// Symbol for [code], e.g. `₹` for `INR`.
  static String symbolFor(String code) {
    return NumberFormat.simpleCurrency(name: code).currencySymbol;
  }
}
