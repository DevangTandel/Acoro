import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Pause after the last keystroke before the Transactions list is filtered.
const Duration transactionSearchDebounce = Duration(milliseconds: 250);

/// Search field for the Transactions tab.
///
/// [onQueryChanged] runs once, [transactionSearchDebounce] after typing pauses.
/// Filter chips stay outside this widget and apply on tap.
class TransactionSearchField extends StatefulWidget {
  const TransactionSearchField({
    required this.onQueryChanged,
    this.debounce = transactionSearchDebounce,
    super.key,
  });

  final ValueChanged<String> onQueryChanged;
  final Duration debounce;

  @override
  State<TransactionSearchField> createState() => _TransactionSearchFieldState();
}

class _TransactionSearchFieldState extends State<TransactionSearchField> {
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounce, () {
      if (!mounted) return;
      widget.onQueryChanged(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return TextField(
      key: const Key('tx_search_field'),
      decoration: InputDecoration(
        hintText: 'Search transactions, merchants...',
        hintStyle: TextStyle(color: financeColors.onSurfaceVariant),
        prefixIcon: Icon(
          Icons.search,
          size: 20,
          color: financeColors.onSurfaceVariant,
        ),
        suffixIcon: Icon(
          Icons.tune_rounded,
          size: 20,
          color: financeColors.onSurfaceVariant,
        ),
        filled: true,
        fillColor: financeColors.surfaceContainerLow,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: _onChanged,
    );
  }
}
