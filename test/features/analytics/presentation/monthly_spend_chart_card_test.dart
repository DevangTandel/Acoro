import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/presentation/widgets/monthly_spend_chart_card.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';

void main() {
  final rent2026 = TransactionEntity(
    id: 'tx_2026',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('1000.00'),
    accountId: 'acc',
    occurredAt: DateTime.utc(2026, 3, 2),
    createdAt: DateTime.utc(2026, 3, 2),
  );
  final rent2024 = TransactionEntity(
    id: 'tx_2024',
    title: 'Old rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('40.00'),
    accountId: 'acc',
    occurredAt: DateTime.utc(2024, 3, 2),
    createdAt: DateTime.utc(2024, 3, 2),
  );

  testWidgets(
    'year chip keeps its year and skips scans when the ledger is unchanged',
    (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ledger = TransactionState(allTransactions: [rent2026, rent2024]);
      var transactions = ledger.allTransactions;
      var currency = 'USD';
      var reference = DateTime(2026, 6, 15);
      late StateSetter rebuild;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return MonthlySpendBarChartCard(
                  transactions: transactions,
                  primaryCurrencyCode: currency,
                  referenceDate: reference,
                );
              },
            ),
          ),
        ),
      );

      MonthlySpendBarChartCardState chart() =>
          tester.state<MonthlySpendBarChartCardState>(
            find.byType(MonthlySpendBarChartCard),
          );

      expect(find.text('Year - 2026'), findsOneWidget);
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);

      await tester.tap(find.byKey(const Key('monthly_spend_year_chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Year - 2024').last);
      await tester.pumpAndSettle();

      expect(find.text('Year - 2024'), findsOneWidget);
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 2);

      final shownLedger = transactions;
      rebuild(() => transactions = ledger.allTransactions);
      await tester.pump();

      expect(identical(shownLedger, transactions), isFalse);
      expect(shownLedger, transactions);

      expect(find.text('Year - 2024'), findsOneWidget);
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 2);

      rebuild(() => currency = 'EUR');
      await tester.pump();

      expect(find.text('Year - 2024'), findsOneWidget);
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 3);

      rebuild(() => reference = DateTime(2027, 1, 2));
      await tester.pump();

      expect(find.text('Year - 2024'), findsOneWidget);
      expect(chart().yearScanCount, 2);
      expect(chart().barScanCount, 3);

      rebuild(
        () => transactions = [
          ...transactions,
          TransactionEntity(
            id: 'tx_new',
            title: 'Coffee',
            type: TransactionType.expense,
            amount: Money.fromDecimalString('5.00'),
            accountId: 'acc',
            occurredAt: DateTime.utc(2024, 4, 2),
            createdAt: DateTime.utc(2024, 4, 2),
          ),
        ],
      );
      await tester.pump();

      expect(chart().yearScanCount, 3);
      expect(chart().barScanCount, 4);
    },
  );
}
