import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';

/// Full (uncapped) list of upcoming recurring bills and credit/loan balances.
///
/// Tapping a row or action closes the sheet first, then forwards to the
/// caller so navigation happens from the Home context, not the sheet's.
Future<void> showUpcomingBillsSheet(
  BuildContext context, {
  required List<PlannedBillItem> bills,
  String? primaryCurrencyCode,
  ValueChanged<PlannedBillItem>? onBillTap,
  ValueChanged<PlannedBillItem>? onBillAction,
}) {
  return showFormBottomSheet<void>(
    context: context,
    builder: (ctx) => UpcomingBillsSheet(
      bills: bills,
      primaryCurrencyCode: primaryCurrencyCode,
      onBillTap: onBillTap == null
          ? null
          : (bill) {
              Navigator.of(ctx).pop();
              onBillTap(bill);
            },
      onBillAction: onBillAction == null
          ? null
          : (bill) {
              Navigator.of(ctx).pop();
              onBillAction(bill);
            },
    ),
  );
}

class UpcomingBillsSheet extends StatelessWidget {
  const UpcomingBillsSheet({
    required this.bills,
    this.primaryCurrencyCode,
    this.onBillTap,
    this.onBillAction,
    super.key,
  });

  final List<PlannedBillItem> bills;
  final String? primaryCurrencyCode;
  final ValueChanged<PlannedBillItem>? onBillTap;
  final ValueChanged<PlannedBillItem>? onBillAction;

  @override
  Widget build(BuildContext context) {
    final dueSoon = [
      for (final b in bills)
        if (b.kind == PlannedBillKind.recurring) b,
    ];
    final liabilities = [
      for (final b in bills)
        if (b.kind == PlannedBillKind.liability) b,
    ];

    return FormBottomSheetScaffold(
      title: 'Upcoming',
      actions: const [],
      body: Column(
        key: const Key('upcoming_bills_sheet'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bills.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text('Nothing upcoming.'),
            ),
          if (dueSoon.isNotEmpty)
            _Group(
              label: 'Due in the next 7 days',
              children: [
                for (final bill in dueSoon)
                  BillReminderTile(
                    item: bill,
                    primaryCurrencyCode: primaryCurrencyCode,
                    onTap: onBillTap == null ? null : () => onBillTap!(bill),
                  ),
              ],
            ),
          if (liabilities.isNotEmpty) ...[
            if (dueSoon.isNotEmpty) const SizedBox(height: AppSpacing.md),
            _Group(
              label: 'Credit & loans',
              children: [
                for (final bill in liabilities)
                  BillReminderTile(
                    item: bill,
                    primaryCurrencyCode: primaryCurrencyCode,
                    onTap: onBillTap == null ? null : () => onBillTap!(bill),
                    actionLabel: PlanningAndBillsSection.liabilityActionLabel,
                    onActionTap: onBillAction == null
                        ? null
                        : () => onBillAction!(bill),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: financeColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final child in children) ...[
          child,
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
