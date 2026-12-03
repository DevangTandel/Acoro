import 'package:flutter/material.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';

/// Dark-glass net-worth hero aligned with Home's balance card.
class NetWorthHeroHeader extends StatelessWidget {
  const NetWorthHeroHeader({
    required this.totalNetWorth,
    this.primaryCurrencyCode,
    this.monthlyChangeAmount,
    this.monthlyChangePercent = 0,
    this.assetsTotal,
    this.liabilitiesTotal,
    this.assetCount,
    this.liabilityCount,
    this.balanceKey,
    super.key,
  });

  final Money totalNetWorth;
  final String? primaryCurrencyCode;
  final Money? monthlyChangeAmount;
  final double monthlyChangePercent;
  final Money? assetsTotal;
  final Money? liabilitiesTotal;
  final int? assetCount;
  final int? liabilityCount;
  final Key? balanceKey;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final hero = financeColors.heroCardDark;
    final effectiveChange =
        monthlyChangeAmount ?? Money.zero(currencyCode: currencyCode);
    final isNegativeChange = effectiveChange.isNegative;
    final changeSign = isNegativeChange ? '' : '+';
    final changeColor = isNegativeChange
        ? financeColors.expense
        : financeColors.income;

    final pctStr = monthlyChangePercent.abs().toStringAsFixed(1);
    final subtitleText =
        '$changeSign${effectiveChange.format(currencyCode: currencyCode)} ($pctStr%) this month';

    final assets = assetsTotal;
    final liabilities = liabilitiesTotal;
    final showSplit = assets != null && liabilities != null;
    final assetsMajor = assets?.majorAmount.abs() ?? 0.0;
    final liabilitiesMajor = liabilities?.majorAmount.abs() ?? 0.0;
    final splitDenom = assetsMajor + liabilitiesMajor;
    final assetsShare = splitDenom > 0 ? assetsMajor / splitDenom : 1.0;

    return Container(
      key: const Key('accounts_net_worth_hero'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(hero, financeColors.brandPurple, 0.16)!,
            hero,
            Color.lerp(hero, const Color(0xFF0B0D12), 0.35)!,
          ],
          stops: const [0.0, 0.52, 1.0],
        ),
        boxShadow: AppShadows.card,
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -18,
            top: -30,
            child: IgnorePointer(
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      financeColors.brandPurple.withValues(alpha: 0.32),
                      financeColors.brandPurple.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -36,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(80),
                  gradient: RadialGradient(
                    colors: [
                      financeColors.brandCoral.withValues(alpha: 0.18),
                      financeColors.brandCoral.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL NET WORTH',
                style: AppTheme.labelMdStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  totalNetWorth.format(currencyCode: currencyCode),
                  key: balanceKey,
                  style: AppTheme.dataMonoStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isNegativeChange
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
                      size: 15,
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
              ),
              if (showSplit) ...[
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (assetsShare * 1000).round().clamp(1, 999),
                          child: ColoredBox(color: financeColors.brandPurple),
                        ),
                        Expanded(
                          flex: ((1 - assetsShare) * 1000).round().clamp(
                            1,
                            999,
                          ),
                          child: ColoredBox(color: financeColors.brandCoral),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _HeroSplitChip(
                        label: 'Assets',
                        amount: assets.format(currencyCode: currencyCode),
                        countLabel: _countLabel(assetCount, 'account'),
                        accent: financeColors.brandPurple,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HeroSplitChip(
                        label: 'Liabilities',
                        amount: liabilities.format(currencyCode: currencyCode),
                        countLabel: _countLabel(liabilityCount, 'account'),
                        accent: financeColors.brandCoral,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static String _countLabel(int? count, String noun) {
    if (count == null) return '';
    if (count == 1) return '1 $noun';
    return '$count ${noun}s';
  }
}

class _HeroSplitChip extends StatelessWidget {
  const _HeroSplitChip({
    required this.label,
    required this.amount,
    required this.countLabel,
    required this.accent,
  });

  final String label;
  final String amount;
  final String countLabel;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: AppTheme.dataMonoStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          if (countLabel.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              countLabel,
              style: TextStyle(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Grouped section (`Assets` or `Liabilities`) with accent header + account cards.
class AccountGroupSection extends StatelessWidget {
  const AccountGroupSection({
    required this.title,
    required this.groupTotal,
    required this.accounts,
    required this.onAccountTap,
    this.primaryCurrencyCode,
    this.selectedAccountId,
    super.key,
  });

  final String title;
  final Money groupTotal;
  final List<Account> accounts;
  final ValueChanged<Account> onAccountTap;
  final String? primaryCurrencyCode;
  final String? selectedAccountId;

  bool get _isLiabilityGroup => title.toLowerCase().contains('liabilit');

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final accent = _isLiabilityGroup
        ? financeColors.brandCoral
        : financeColors.brandPurple;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isLiabilityGroup
                        ? Icons.credit_card_rounded
                        : Icons.savings_rounded,
                    size: 14,
                    color: accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${accounts.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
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
        const SizedBox(height: 12),
        for (var i = 0; i < accounts.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          AccountItemCard(
            account: accounts[i],
            primaryCurrencyCode: primaryCurrencyCode,
            isSelected: accounts[i].id == selectedAccountId,
            onTap: () => onAccountTap(accounts[i]),
          ),
        ],
      ],
    );
  }
}

/// Compact account row card with type accent and optional credit utilization.
class AccountItemCard extends StatelessWidget {
  const AccountItemCard({
    required this.account,
    required this.onTap,
    this.primaryCurrencyCode,
    this.isSelected = false,
    super.key,
  });

  final Account account;
  final VoidCallback onTap;
  final String? primaryCurrencyCode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final utilization = account.creditUtilizationRatio;
    final isLiability = account.isLiability;
    final accent = isLiability
        ? financeColors.brandCoral
        : financeColors.brandPurple;
    final balanceColor = account.balance.isNegative
        ? financeColors.expense
        : financeColors.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: 0.08)
                : financeColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: isSelected
                  ? accent.withValues(alpha: 0.35)
                  : financeColors.outlineVariant.withValues(alpha: 0.45),
            ),
            boxShadow: isSelected ? null : AppShadows.cardSoft,
          ),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              accent.withValues(alpha: 0.18),
                              accent.withValues(alpha: 0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          FinanceIconRegistry.fromKey(account.iconKey),
                          size: 20,
                          color: accent,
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
                                fontWeight: FontWeight.w700,
                                color: financeColors.onSurface,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              account.type.label,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: financeColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              account.balance.format(
                                currencyCode: currencyCode,
                              ),
                              style: AppTheme.dataMonoStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: balanceColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (utilization != null &&
                      account.availableCredit != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                      child: LinearProgressIndicator(
                        value: utilization.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: financeColors.surfaceContainerLow,
                        color: utilization > 0.8
                            ? financeColors.expense
                            : accent,
                      ),
                    ),
                    const SizedBox(height: 5),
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
            ),
          ),
        ),
      ),
    );
  }
}
