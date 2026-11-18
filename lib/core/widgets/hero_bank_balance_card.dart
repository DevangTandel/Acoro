import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Hero dark charcoal bank card with a vibrant purple stacked card peeking out above it,
/// masked card numbers, and a dual-circle card network emblem (matching Screen 1).
class HeroBankBalanceCard extends StatelessWidget {
  const HeroBankBalanceCard({
    required this.formattedBalance,
    this.balanceKey,
    this.label = 'Total Balance',
    this.cardNumber = '2644   7545   3867   1965',
    this.onMoreTap,
    super.key,
  });

  final String formattedBalance;
  final Key? balanceKey;
  final String label;
  final String cardNumber;
  final VoidCallback? onMoreTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Stacked purple card peeking above the dark hero card
        FractionallySizedBox(
          widthFactor: 0.86,
          child: Container(
            height: 12,
            decoration: BoxDecoration(
              color: financeColors.brandPurple,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: financeColors.heroCardDark,
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            boxShadow: [
              BoxShadow(
                color: financeColors.heroCardDark.withValues(alpha: 0.14),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFB4B6C4),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onMoreTap,
                    child: const Icon(
                      Icons.more_horiz,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formattedBalance,
                  key: balanceKey,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      cardNumber,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF9E9FB0),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const _MastercardCirclesBadge(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MastercardCirclesBadge extends StatelessWidget {
  const _MastercardCirclesBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 24,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xFFEB001B),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 0,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
