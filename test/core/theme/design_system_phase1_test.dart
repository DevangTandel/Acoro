import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';

void main() {
  group('Phase 1: DESIGN.md Theme Tokens & Atomic Components', () {
    test('FinanceColors.light matches DESIGN.md hex tokens and 8px spacing scale', () {
      const colors = FinanceColors.light;

      expect(colors.surface, const Color(0xFFF8F9FF));
      expect(colors.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(colors.surfaceContainerLow, const Color(0xFFEFF4FF));
      expect(colors.onSurface, const Color(0xFF0B1C30));
      expect(colors.primaryNavy, const Color(0xFF000000));
      expect(colors.income, const Color(0xFF006C49));
      expect(colors.expense, const Color(0xFFBA1A1A));

      expect(AppSpacing.xs, 4.0);
      expect(AppSpacing.sm, 8.0);
      expect(AppSpacing.md, 16.0);
      expect(AppSpacing.lg, 24.0);
      expect(AppSpacing.radiusLg, 16.0);
    });

    testWidgets(
      'SurfaceCard, SectionHeader, and StatusPillBadge render and handle interactions',
      (tester) async {
        var actionTapped = false;
        var cardTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Column(
                children: [
                  SectionHeader(
                    title: 'Planning & Bills',
                    actionLabel: 'View All',
                    onActionTap: () => actionTapped = true,
                  ),
                  SurfaceCard(
                    tier: SurfaceCardTier.aiLayer,
                    onTap: () => cardTapped = true,
                    child: const StatusPillBadge(
                      label: '+4.2%',
                      color: Color(0xFF006C49),
                      icon: Icons.trending_up,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Planning & Bills'), findsOneWidget);
        expect(find.text('View All'), findsOneWidget);
        expect(find.text('+4.2%'), findsOneWidget);

        await tester.tap(find.text('View All'));
        expect(actionTapped, isTrue);

        await tester.tap(find.text('+4.2%'));
        expect(cardTapped, isTrue);
      },
    );
  });
}
