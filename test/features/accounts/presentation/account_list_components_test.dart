import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';

void main() {
  testWidgets(
    'Phase 2: NetWorthHeroHeader, AccountGroupSection, and AccountItemCard render Assets & Liabilities matching design',
    (tester) async {
      Account? tappedAccount;

      final assetAccounts = [
        Account(
          id: 'acc_chase',
          name: 'Chase Checking',
          type: AccountType.bankAccount,
          balance: Money.fromDecimalString('15000.00'),
          iconKey: 'account_balance',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        Account(
          id: 'acc_ally',
          name: 'Ally High-Yield',
          type: AccountType.savings,
          balance: Money.fromDecimalString('40000.00'),
          iconKey: 'savings',
          createdAt: DateTime.utc(2026, 1, 2),
        ),
        Account(
          id: 'acc_vanguard',
          name: 'Vanguard Index',
          type: AccountType.investment,
          balance: Money.fromDecimalString('78500.00'),
          iconKey: 'trending_up',
          createdAt: DateTime.utc(2026, 1, 3),
        ),
        Account(
          id: 'acc_coinbase',
          name: 'Coinbase',
          type: AccountType.wallet,
          balance: Money.fromDecimalString('1500.00'),
          iconKey: 'account_balance_wallet',
          createdAt: DateTime.utc(2026, 1, 4),
        ),
      ];

      final liabilityAccounts = [
        Account(
          id: 'acc_amex',
          name: 'Amex Platinum',
          type: AccountType.creditCard,
          balance: Money.fromDecimalString('-2500.00'),
          iconKey: 'credit_card',
          createdAt: DateTime.utc(2026, 1, 5),
        ),
        Account(
          id: 'acc_loan',
          name: 'Auto Loan',
          type: AccountType.loan,
          balance: Money.fromDecimalString('-8000.00'),
          iconKey: 'directions_car',
          createdAt: DateTime.utc(2026, 1, 6),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  NetWorthHeroHeader(
                    totalNetWorth: Money.fromDecimalString('124500.00'),
                    monthlyChangeAmount: Money.fromDecimalString('2450.00'),
                    monthlyChangePercent: 3.2, // explicit real delta for display test
                    balanceKey: const Key('net_worth_amount_text'),
                  ),
                  AccountGroupSection(
                    title: 'Assets',
                    groupTotal: Money.fromDecimalString('135000.00'),
                    accounts: assetAccounts,
                    onAccountTap: (a) => tappedAccount = a,
                  ),
                  AccountGroupSection(
                    title: 'Liabilities',
                    groupTotal: Money.fromDecimalString('-10500.00'),
                    accounts: liabilityAccounts,
                    onAccountTap: (a) => tappedAccount = a,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Hero header assertions
      expect(find.text('TOTAL NET WORTH'), findsOneWidget);
      expect(find.text(r'$124,500.00'), findsOneWidget);
      expect(find.text(r'+$2,450.00 (3.2%) this month'), findsOneWidget);

      // Assets group assertions
      expect(find.text('Assets'), findsOneWidget);
      expect(find.text(r'$135,000.00'), findsOneWidget);
      expect(find.text('Chase Checking'), findsOneWidget);
      expect(find.text('Bank account'), findsOneWidget);
      expect(find.text(r'$15,000.00'), findsOneWidget);
      expect(find.text('Ally High-Yield'), findsOneWidget);
      expect(find.text('Savings'), findsOneWidget);
      expect(find.text('Vanguard Index'), findsOneWidget);
      expect(find.text('Coinbase'), findsOneWidget);

      // Liabilities group assertions
      expect(find.text('Liabilities'), findsOneWidget);
      expect(find.text(r'-$10,500.00'), findsOneWidget);
      expect(find.text('Amex Platinum'), findsOneWidget);
      expect(find.text('Credit Card'), findsOneWidget);
      expect(find.text(r'-$2,500.00'), findsOneWidget);
      expect(find.text('Auto Loan'), findsOneWidget);
      expect(find.text('Loan'), findsOneWidget);
      expect(find.text(r'-$8,000.00'), findsOneWidget);

      await tester.tap(find.text('Chase Checking'));
      expect(tappedAccount?.id, 'acc_chase');
    },
  );
}
