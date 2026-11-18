import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';

void main() {
  group('Phase 1: DESIGN.md Theme Tokens & Atomic Components', () {
    test('FinanceColors.light matches fresh-theme tokens and spacing scale', () {
      const colors = FinanceColors.light;

      expect(colors.surface, const Color(0xFFF4F5F7));
      expect(colors.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(colors.surfaceContainerLow, const Color(0xFFF0F1F5));
      expect(colors.onSurface, const Color(0xFF1A1D26));
      expect(colors.primaryNavy, const Color(0xFF7C4DFF));
      expect(colors.brandPurple, const Color(0xFF7C4DFF));
      expect(colors.brandCoral, const Color(0xFFFF6B4A));
      expect(colors.heroCardDark, const Color(0xFF252A32));
      expect(colors.income, const Color(0xFF0F9F6E));
      expect(colors.expense, const Color(0xFFE11D48));

      expect(AppSpacing.xs, 4.0);
      expect(AppSpacing.sm, 8.0);
      expect(AppSpacing.md, 16.0);
      expect(AppSpacing.lg, 24.0);
      expect(AppSpacing.radiusLg, 14.0);
      expect(AppSpacing.radiusXl, 28.0);
      expect(AppShadows.card, isNotEmpty);
      expect(AppShadows.dock, isNotEmpty);
      expect(AppShadows.coralFab(colors.brandCoral), isNotEmpty);
      expect(AdaptiveScaffoldShell.contentBottomInset, greaterThan(0));
    });


    test('lightTheme wires purple primary and coral FAB', () {
      final theme = AppTheme.lightTheme;
      expect(theme.colorScheme.primary, const Color(0xFF7C4DFF));
      expect(theme.colorScheme.secondary, const Color(0xFFFF6B4A));
      expect(
        theme.floatingActionButtonTheme.backgroundColor,
        const Color(0xFFFF6B4A),
      );
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
        const Color(0xFF7C4DFF),
      );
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
                    title: 'Credit & loans',
                    actionLabel: 'View All',
                    onActionTap: () => actionTapped = true,
                  ),
                  SurfaceCard(
                    tier: SurfaceCardTier.aiLayer,
                    onTap: () => cardTapped = true,
                    child: const StatusPillBadge(
                      label: '+4.2%',
                      color: Color(0xFF0F9F6E),
                      icon: Icons.trending_up,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Credit & loans'), findsOneWidget);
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
