import 'package:flutter/material.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';

/// Reusable metric tile used inside the 2x2 grid of [HeroBalanceOverviewCard]
/// (`INCOME`, `EXPENSES`, `SAVINGS RATE`, `NET WORTH`).
class MetricStatTile extends StatelessWidget {
  const MetricStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      tier: SurfaceCardTier.tonalLow,
      padding: const EdgeInsets.all(12),
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 12, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.labelMdStyle(
                    fontSize: 10,
                    color: valueColor ?? financeColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.dataMonoStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: valueColor ?? financeColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal hero: Total Balance first, then one glass card per active account.
class HeroBalanceCarousel extends StatelessWidget {
  const HeroBalanceCarousel({
    required this.metrics,
    required this.accounts,
    this.primaryCurrencyCode,
    this.balanceKey,
    this.onAccountTap,
    super.key,
  });

  final DashboardSummaryMetrics metrics;
  final List<Account> accounts;
  final String? primaryCurrencyCode;
  final Key? balanceKey;
  final ValueChanged<Account>? onAccountTap;

  static const double _cardHeight = 156;

  @override
  Widget build(BuildContext context) {
    final activeAccounts = accounts.where((a) => !a.isArchived).toList();
    if (activeAccounts.isEmpty) {
      return HeroBalanceOverviewCard(
        metrics: metrics,
        primaryCurrencyCode: primaryCurrencyCode,
        balanceKey: balanceKey,
      );
    }

    return SizedBox(
      key: const Key('hero_balance_carousel'),
      height: _cardHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: 1 + activeAccounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final width = MediaQuery.sizeOf(context).width * 0.82;
          if (index == 0) {
            return SizedBox(
              width: width,
              child: HeroBalanceOverviewCard(
                metrics: metrics,
                primaryCurrencyCode: primaryCurrencyCode,
                balanceKey: balanceKey,
              ),
            );
          }
          final account = activeAccounts[index - 1];
          return SizedBox(
            width: width,
            child: HeroAccountBalanceCard(
              account: account,
              primaryCurrencyCode: primaryCurrencyCode,
              onTap: onAccountTap == null ? null : () => onAccountTap!(account),
            ),
          );
        },
      ),
    );
  }
}

/// Dark glass "Total Balance" hero — charcoal card, soft mesh glow, large white amount.
class HeroBalanceOverviewCard extends StatelessWidget {
  const HeroBalanceOverviewCard({
    required this.metrics,
    this.primaryCurrencyCode,
    this.balanceKey,
    super.key,
  });

  final DashboardSummaryMetrics metrics;
  final String? primaryCurrencyCode;
  final Key? balanceKey;

  static String _accountCountLabel(int count) {
    if (count <= 0) return 'No accounts';
    return count == 1 ? '1 account' : '$count accounts';
  }

  static String? _monthChangeLabel(
    DashboardSummaryMetrics metrics,
    String currencyCode,
  ) {
    if (!metrics.hasMonthlyActivity) return null;
    final net = metrics.monthlyNetCashflow;
    final amount = net.abs().format(currencyCode: currencyCode);
    if (net.isPositive) return '+$amount this month';
    if (net.isNegative) return '−$amount this month';
    return '$amount this month';
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final accountLabel = _accountCountLabel(metrics.activeAccountCount);
    final monthLabel = _monthChangeLabel(metrics, currencyCode);

    return SizedBox(
      height: HeroBalanceCarousel._cardHeight,
      child: _HeroGlassCard(
        key: const Key('hero_balance_glass_card'),
        accent: financeColors.brandPurple,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total Balance',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                metrics.currentBalance.format(currencyCode: currencyCode),
                key: balanceKey,
                style: AppTheme.dataMonoStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const Spacer(),
            Row(
              spacing: 8,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    accountLabel,
                    key: const Key('hero_account_count_label'),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ),
                if (monthLabel != null)
                  Flexible(
                    child: Text(
                      monthLabel,
                      key: const Key('hero_month_change_label'),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Per-account glass card shown after Total in [HeroBalanceCarousel].
class HeroAccountBalanceCard extends StatelessWidget {
  const HeroAccountBalanceCard({
    required this.account,
    this.primaryCurrencyCode,
    this.onTap,
    super.key,
  });

  final Account account;
  final String? primaryCurrencyCode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final accent = account.isLiability
        ? financeColors.brandCoral
        : financeColors.brandPurple;

    return SizedBox(
      height: HeroBalanceCarousel._cardHeight,
      child: _HeroGlassCard(
        key: Key('hero_account_card_${account.id}'),
        accent: accent,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    FinanceIconRegistry.fromKey(account.iconKey),
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        account.type.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              'Balance',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                account.balance.format(currencyCode: currencyCode),
                style: AppTheme.dataMonoStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroGlassCard extends StatelessWidget {
  const _HeroGlassCard({
    required this.accent,
    required this.child,
    this.onTap,
    super.key,
  });

  final Color accent;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final hero = financeColors.heroCardDark;

    final content = Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(hero, accent, 0.16)!,
            hero,
            Color.lerp(hero, const Color(0xFF0B0D12), 0.35)!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        boxShadow: AppShadows.card,
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -10,
            bottom: -28,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(80),
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.07),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: content,
      ),
    );
  }
}

/// Insights card (`SurfaceCardTier.aiLayer`) with accent badge,
/// highlighted insight quote, and full-width `View Insights` button.
class AiCoachInsightCard extends StatelessWidget {
  const AiCoachInsightCard({
    required this.headline,
    required this.highlight,
    this.onViewInsightsTap,
    super.key,
  });

  final String headline;
  final String highlight;
  final VoidCallback? onViewInsightsTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      tier: SurfaceCardTier.aiLayer,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: financeColors.aiContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.insights_rounded,
                  size: 15,
                  color: financeColors.aiAccent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'INSIGHTS',
                style: AppTheme.labelMdStyle(color: financeColors.aiAccent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"$headline $highlight"',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: FilledButton(
              key: const Key('ai_coach_view_insights_button'),
              style: FilledButton.styleFrom(
                backgroundColor: financeColors.brandPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
              onPressed: onViewInsightsTap,
              child: const Text(
                'View Insights',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact Level-1 card displaying `CASH FLOW TODAY`, signed daily total, and transaction count.
class TodayCashflowBanner extends StatelessWidget {
  const TodayCashflowBanner({
    required this.todayNetCashflow,
    required this.todayTransactionCount,
    this.isNegative = false,
    super.key,
  });

  factory TodayCashflowBanner.fromMetrics({
    required DashboardSummaryMetrics metrics,
    String? currencyCode,
    Key? key,
  }) {
    final formatted = metrics.todayNetCashflow.isPositive
        ? '+${metrics.todayNetCashflow.format(currencyCode: currencyCode)}'
        : metrics.todayNetCashflow.format(currencyCode: currencyCode);
    return TodayCashflowBanner(
      key: key,
      todayNetCashflow: formatted,
      todayTransactionCount: metrics.todayTransactionCount,
      isNegative: metrics.todayNetCashflow.isNegative,
    );
  }

  final String todayNetCashflow;
  final int todayTransactionCount;
  final bool isNegative;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txLabel = todayTransactionCount == 1
        ? '1 Transaction'
        : '$todayTransactionCount Transactions';

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CASH FLOW TODAY',
            style: AppTheme.labelMdStyle(
              fontSize: 10,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                todayNetCashflow,
                key: const Key('today_cashflow_amount_text'),
                style: AppTheme.dataMonoStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: isNegative
                      ? financeColors.expense
                      : financeColors.income,
                ),
              ),
              Text(
                txLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
