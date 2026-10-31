import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_detail_calculator.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_detail_cards.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  testWidgets(
    'Phase 2: AccountDetailHeaderCard, AccountQuickActionsCard (no Reconcile), AccountMonthlySummaryCard, AccountBalanceHistoryCard, and AccountRecentActivityCard render cleanly',
    (tester) async {
      var depositTapped = false;
      var transferTapped = false;
      var editTapped = false;
      var rangeChangedTo = BalanceHistoryRange.sixMonths;

      final account = Account(
        id: 'acc_ef',
        name: 'Emergency Fund',
        type: AccountType.savings,
        balance: Money.fromDecimalString('45280.00'),
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final summary = AccountDetailSummary(
        account: account,
        maskedSubtitle: 'High-Yield Savings • ****4829',
        availableBalance: Money.fromDecimalString('45280.00'),
        thisMonthMoneyIn: Money.fromDecimalString('2500.00'),
        thisMonthMoneyOut: Money.fromDecimalString('150.00'),
        thisMonthNetChange: Money.fromDecimalString('2350.00'),
        range: BalanceHistoryRange.sixMonths,
        balanceHistoryPoints: const [
          38000,
          39500,
          39000,
          41200,
          40800,
          44900,
          45280,
        ],
        recentTransactions: [
          TransactionEntity(
            id: 'tx_1',
            title: 'Transfer from Checking',
            type: TransactionType.transfer,
            amount: Money.fromDecimalString('1500.00'),
            accountId: 'acc_checking',
            destinationAccountId: 'acc_ef',
            occurredAt: DateTime.utc(2026, 10, 24),
            createdAt: DateTime.utc(2026, 10, 24),
          ),
          TransactionEntity(
            id: 'tx_2',
            title: 'Property Tax Payment',
            type: TransactionType.expense,
            amount: Money.fromDecimalString('150.00'),
            accountId: 'acc_ef',
            categoryId: 'cat_housing',
            occurredAt: DateTime.utc(2026, 9, 28),
            createdAt: DateTime.utc(2026, 9, 28),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  AccountDetailHeaderCard(summary: summary),
                  AccountQuickActionsCard(
                    onDepositTap: () => depositTapped = true,
                    onTransferTap: () => transferTapped = true,
                    onEditTap: () => editTapped = true,
                  ),
                  AccountMonthlySummaryCard(summary: summary),
                  AccountBalanceHistoryCard(
                    points: summary.balanceHistoryPoints,
                    selectedRange: summary.range,
                    onRangeChanged: (r) => rangeChangedTo = r,
                  ),
                  AccountRecentActivityCard(
                    accountId: account.id,
                    transactions: summary.recentTransactions,
                    categoriesById: const {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Header card assertions
      expect(find.text('Emergency Fund'), findsOneWidget);
      expect(find.text('High-Yield Savings • ****4829'), findsOneWidget);
      expect(find.text('Current Balance'), findsOneWidget);
      expect(find.text('Available Balance'), findsOneWidget);
      expect(find.text(r'$45,280.00'), findsNWidgets(2));

      // Quick Actions assertions (Deposit, Transfer, Edit present; Reconcile absent)
      expect(find.text('Deposit Funds'), findsOneWidget);
      expect(find.text('Transfer'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Reconcile'), findsNothing);

      await tester.tap(find.byKey(const Key('account_detail_deposit_button')));
      await tester.tap(find.byKey(const Key('account_detail_transfer_button')));
      await tester.tap(find.byKey(const Key('account_detail_edit_button')));
      expect(depositTapped, isTrue);
      expect(transferTapped, isTrue);
      expect(editTapped, isTrue);

      // This Month summary assertions
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Money In'), findsOneWidget);
      expect(find.text(r'+$2,500.00'), findsOneWidget);
      expect(find.text('Money Out'), findsOneWidget);
      expect(find.text(r'-$150.00'), findsNWidgets(2)); // In summary and recent activity
      expect(find.text('Net Change'), findsOneWidget);
      expect(find.text(r'+$2,350.00'), findsOneWidget);

      // Balance History assertions
      expect(find.text('1M'), findsOneWidget);
      expect(find.text('6M'), findsOneWidget);
      expect(find.text('YTD'), findsOneWidget);
      final ytdFinder =
          find.byKey(const Key('balance_history_range_yearToDate'));
      await tester.ensureVisible(ytdFinder);
      await tester.pumpAndSettle();
      await tester.tap(ytdFinder);
      expect(rangeChangedTo, BalanceHistoryRange.yearToDate);

      // Recent Activity assertions
      expect(find.text('Recent Activity'), findsOneWidget);
      expect(find.text('View All →'), findsOneWidget);
      expect(find.text('Transfer from Checking'), findsOneWidget);
      expect(find.text(r'+$1,500.00'), findsOneWidget);
      expect(find.text('Property Tax Payment'), findsOneWidget);
    },
  );
}
