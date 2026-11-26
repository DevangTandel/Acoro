import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

void main() {
  final checking = Account(
    id: 'acc_checking',
    name: 'Main Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('5000.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final savings = Account(
    id: 'acc_savings',
    name: 'Rainy Day',
    type: AccountType.savings,
    balance: Money.fromDecimalString('900.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final visa = Account(
    id: 'acc_visa',
    name: 'Visa Card',
    type: AccountType.creditCard,
    balance: Money.fromDecimalString('-1250.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );

  Future<void> pumpForm(
    WidgetTester tester, {
    String? initialAccountId,
    String? initialDestinationAccountId,
    Money? initialAmount,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: TransactionFormScreen(
          accounts: [checking, savings, visa],
          categories: const [],
          initialType: TransactionType.transfer,
          initialAccountId: initialAccountId,
          initialDestinationAccountId: initialDestinationAccountId,
          initialAmount: initialAmount,
        ),
      ),
    );
  }

  String amountText(WidgetTester tester) => tester
      .widget<TextFormField>(find.byKey(const Key('tx_amount_field')))
      .controller!
      .text;

  testWidgets('prefills source, destination and amount for a payment', (
    tester,
  ) async {
    await pumpForm(
      tester,
      initialAccountId: checking.id,
      initialDestinationAccountId: visa.id,
      initialAmount: Money.fromDecimalString('1250.00'),
    );

    expect(amountText(tester), '1250.00');
    expect(find.text('Main Checking'), findsOneWidget);
    expect(find.text('Visa Card'), findsOneWidget);
    expect(find.text('Rainy Day'), findsNothing);
  });

  testWidgets('ignores a destination equal to the source account', (
    tester,
  ) async {
    await pumpForm(
      tester,
      initialAccountId: visa.id,
      initialDestinationAccountId: visa.id,
    );

    // Falls back to the first other account instead of "Visa → Visa".
    expect(find.text('Visa Card'), findsOneWidget);
    expect(find.text('Main Checking'), findsOneWidget);
  });

  testWidgets('leaves amount empty when no initial amount is given', (
    tester,
  ) async {
    await pumpForm(tester, initialAccountId: checking.id);
    expect(amountText(tester), isEmpty);
  });
}
