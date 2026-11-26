import 'package:flutter/material.dart';

/// Const-safe registry mapping string icon keys stored in Hive to [IconData].
abstract final class FinanceIconRegistry {
  static const Map<String, IconData> _icons = {
    // Account icons
    'account_balance_wallet': Icons.account_balance_wallet_outlined,
    'account_balance': Icons.account_balance_outlined,
    'credit_card': Icons.credit_card_outlined,
    'savings': Icons.savings_outlined,
    'trending_up': Icons.trending_up_outlined,
    'payments': Icons.payments_outlined,

    // Category icons
    'restaurant': Icons.restaurant_outlined,
    'home': Icons.home_outlined,
    'directions_car': Icons.directions_car_outlined,
    'bolt': Icons.bolt_outlined,
    'shopping_bag': Icons.shopping_bag_outlined,
    'medical_services': Icons.medical_services_outlined,
    'work': Icons.work_outline,
    'category': Icons.category_outlined,
    'tune': Icons.tune_rounded,
  };

  static IconData fromKey(String key) {
    return _icons[key] ?? Icons.category_outlined;
  }

  static List<String> get availableKeys => _icons.keys.toList(growable: false);
}
