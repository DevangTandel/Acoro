import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_search_field.dart';

void main() {
  Future<void> pumpField(
    WidgetTester tester, {
    required ValueChanged<String> onQueryChanged,
    required ValueChanged<TransactionType?> onTypeFilter,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              TransactionSearchField(onQueryChanged: onQueryChanged),
              TextButton(
                key: const Key('tx_filter_income'),
                onPressed: () => onTypeFilter(TransactionType.income),
                child: const Text('Income'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('several characters emit one query after 250ms', (tester) async {
    final queries = <String>[];
    await pumpField(tester, onQueryChanged: queries.add, onTypeFilter: (_) {});

    await tester.enterText(find.byKey(const Key('tx_search_field')), 't');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('tx_search_field')), 'tr');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('tx_search_field')), 'trader');

    expect(queries, isEmpty);
    await tester.pump(const Duration(milliseconds: 249));
    expect(queries, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(queries, ['trader']);
  });

  testWidgets('an income filter applies while search is still waiting', (
    tester,
  ) async {
    final queries = <String>[];
    TransactionType? type;
    await pumpField(
      tester,
      onQueryChanged: queries.add,
      onTypeFilter: (value) => type = value,
    );

    await tester.enterText(find.byKey(const Key('tx_search_field')), 'trader');
    await tester.tap(find.byKey(const Key('tx_filter_income')));
    await tester.pump();

    expect(queries, isEmpty);
    expect(type, TransactionType.income);

    await tester.pump(const Duration(milliseconds: 250));
    expect(queries, ['trader']);
    expect(type, TransactionType.income);
  });
}
