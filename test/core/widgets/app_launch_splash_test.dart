import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/widgets/app_launch_splash.dart';

void main() {
  testWidgets('AppLaunchSplash matches shared size tokens on phone and tablet', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Future<void> assertLogoClamp(Size size) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        const MaterialApp(
          home: AppLaunchSplash(
            totalDuration: Duration(hours: 1),
            onFinished: _noop,
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(AppLaunchSplash));
      final mediaSize = MediaQuery.sizeOf(context);
      final expected = AcoroSplashTokens.logoWidthFor(mediaSize);

      expect(find.byKey(const Key('app_launch_splash_logo')), findsOneWidget);
      final image = tester.widget<Image>(
        find.byKey(const Key('app_launch_splash_logo')),
      );
      expect(image.width, closeTo(expected, 0.5));
      expect(
        image.width,
        inInclusiveRange(
          AcoroSplashTokens.logoMinWidth,
          AcoroSplashTokens.logoMaxWidth,
        ),
      );
    }

    await assertLogoClamp(const Size(390, 844));
    await assertLogoClamp(const Size(1024, 768));
    await assertLogoClamp(const Size(820, 1180));
  });
}

void _noop() {}
