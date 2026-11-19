import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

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

/// Dark glass "Total Balance" hero — charcoal card, soft mesh glow, large white amount.
class HeroBalanceOverviewCard extends StatelessWidget {
  const HeroBalanceOverviewCard({
    required this.metrics,
    this.balanceKey,
    super.key,
  });

  final DashboardSummaryMetrics metrics;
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
    final currencyCode = context.watchPrimaryCurrencyCode();
    final hero = financeColors.heroCardDark;
    final accountLabel = _accountCountLabel(metrics.activeAccountCount);
    final monthLabel = _monthChangeLabel(metrics, currencyCode);

    return Container(
      key: const Key('hero_balance_glass_card'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        // Primary hero — keep large radius; most other cards use radiusLg.
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(hero, financeColors.brandPurple, 0.14)!,
            hero,
            Color.lerp(hero, const Color(0xFF0B0D12), 0.35)!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        // Neutral shadow only — purple BoxShadow bleeds onto the gray canvas.
        boxShadow: AppShadows.card,
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -12,
            top: -24,
            child: IgnorePointer(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      financeColors.brandPurple.withValues(alpha: 0.28),
                      financeColors.brandPurple.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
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
          Column(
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
              const SizedBox(height: 18),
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
        ],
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
                  Icons.auto_awesome_rounded,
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
