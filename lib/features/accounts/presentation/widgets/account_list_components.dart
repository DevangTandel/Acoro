import 'package:flutter/material.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

/// Top hero header matching the Accounts reference design:
/// Uppercase `TOTAL NET WORTH`, large bold tabular amount, and monthly
/// change indicator (real cashflow delta — never a demo placeholder).
class NetWorthHeroHeader extends StatelessWidget {
  const NetWorthHeroHeader({
    required this.totalNetWorth,
    this.monthlyChangeAmount,
    this.monthlyChangePercent = 0,
    this.balanceKey,
    super.key,
  });

  final Money totalNetWorth;
  final Money? monthlyChangeAmount;
  final double monthlyChangePercent;
  final Key? balanceKey;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final effectiveChange = monthlyChangeAmount ??
        Money.zero(currencyCode: currencyCode);
    final isNegativeChange = effectiveChange.isNegative;
    final changeSign = isNegativeChange ? '' : '+';
    final changeColor =
        isNegativeChange ? financeColors.expense : financeColors.income;

    final pctStr = monthlyChangePercent.abs().toStringAsFixed(1);
    final subtitleText =
        '$changeSign${effectiveChange.format(currencyCode: currencyCode)} ($pctStr%) this month';

    return SurfaceCard(
      borderRadius: AppSpacing.radiusXl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TOTAL NET WORTH',
            style: AppTheme.labelMdStyle(
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              totalNetWorth.format(currencyCode: currencyCode),
              key: balanceKey,
              style: AppTheme.dataMonoStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isNegativeChange
                    ? Icons.trending_down_rounded
                    : Icons.trending_up_rounded,
                size: 16,
                color: changeColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  subtitleText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: changeColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grouped section (`Assets` or `Liabilities`) with a header row showing the
/// group title on the left, tabular group total on the right, a thin bottom divider,
/// and the list of [AccountItemCard]s.
class AccountGroupSection extends StatelessWidget {
  const AccountGroupSection({
    required this.title,
    required this.groupTotal,
    required this.accounts,
    required this.onAccountTap,
    this.selectedAccountId,
    super.key,
  });

  final String title;
  final Money groupTotal;
  final List<Account> accounts;
  final ValueChanged<Account> onAccountTap;
  final String? selectedAccountId;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: 4,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              groupTotal.format(currencyCode: currencyCode),
              style: AppTheme.dataMonoStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: financeColors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        const SizedBox(height: 12),
        for (var i = 0; i < accounts.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          AccountItemCard(
            account: accounts[i],
            isSelected: accounts[i].id == selectedAccountId,
            onTap: () => onAccountTap(accounts[i]),
          ),
        ],
      ],
    );
  }
}

/// Clean two-tier Level-1 account card matching the reference screenshot:
/// Top-left circular icon badge + Account Name & Type subtitle;
/// Bottom-right bold tabular balance (`$15,000.00` or `-$2,500.00`).
class AccountItemCard extends StatelessWidget {
  const AccountItemCard({
    required this.account,
    required this.onTap,
    this.isSelected = false,
    super.key,
  });

  final Account account;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final utilization = account.creditUtilizationRatio;

    return SurfaceCard(
      tier: isSelected ? SurfaceCardTier.tonalLow : SurfaceCardTier.level1,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: financeColors.brandPurple.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  FinanceIconRegistry.fromKey(account.iconKey),
                  size: 22,
                  color: financeColors.brandPurple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: financeColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.type.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                account.balance.format(currencyCode: currencyCode),
                style: AppTheme.dataMonoStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
            ),
          ),
          if (utilization != null && account.availableCredit != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              child: LinearProgressIndicator(
                value: utilization.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: financeColors.surfaceContainerLow,
                color: utilization > 0.8
                    ? financeColors.expense
                    : financeColors.brandPurple,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Available Credit: ${account.availableCredit!.format(currencyCode: currencyCode)} '
              '(${(utilization * 100).toStringAsFixed(0)}% used)',
              style: TextStyle(
                fontSize: 11,
                color: financeColors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
