import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand colors + sizing shared with native launch screens.
///
/// Keep [logoWidthFor] in sync with:
/// - iOS `LaunchScreen.storyboard` (0.42 × width, clamp 180–260)
/// - Android `@dimen/splash_logo_*` / launch_background insets
abstract final class AcoroSplashTokens {
  static const Color background = Color(0xFF053026);
  static const String logoAsset =
      'assets/branding/generated/acoro_splash_logo_transparent.png';

  static const double logoMinWidth = 180;
  static const double logoMaxWidth = 260;
  static const double logoWidthFraction = 0.42;

  /// Same math as native splash so handoff doesn't jump in size.
  static double logoWidthFor(Size size) {
    final shortest = size.shortestSide;
    return (shortest * logoWidthFraction).clamp(logoMinWidth, logoMaxWidth);
  }
}

/// Flutter layer after the native splash — same green + logo size, then fade out.
///
/// No scale pulse (that caused size mismatch vs native). Logo stays 1:1 with
/// the native mark and only the overlay opacity animates away.
class AppLaunchSplash extends StatefulWidget {
  const AppLaunchSplash({
    required this.onFinished,
    this.totalDuration = const Duration(milliseconds: 1400),
    super.key,
  });

  final VoidCallback onFinished;
  final Duration totalDuration;

  @override
  State<AppLaunchSplash> createState() => _AppLaunchSplashState();
}

class _AppLaunchSplashState extends State<AppLaunchSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timeline;
  late final Animation<double> _overlayOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AcoroSplashTokens.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    _timeline = AnimationController(
      vsync: this,
      duration: widget.totalDuration,
    );

    // Hold fully opaque (match native), then fade — size never changes.
    _overlayOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween<double>(1), weight: 72),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 0).chain(
          CurveTween(curve: Curves.easeInOutCubic),
        ),
        weight: 28,
      ),
    ]).animate(_timeline);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timeline.forward().whenComplete(() {
        if (!mounted) return;
        widget.onFinished();
      });
    });
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Full-window size (no SafeArea) so center matches native launch screens.
    final mediaSize = MediaQuery.sizeOf(context);
    final logoWidth = AcoroSplashTokens.logoWidthFor(mediaSize);

    return AnimatedBuilder(
      animation: _timeline,
      builder: (context, _) {
        return Opacity(
          opacity: _overlayOpacity.value.clamp(0.0, 1.0),
          child: ColoredBox(
            color: AcoroSplashTokens.background,
            child: Center(
              child: Image.asset(
                AcoroSplashTokens.logoAsset,
                key: const Key('app_launch_splash_logo'),
                width: logoWidth,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
            ),
          ),
        );
      },
    );
  }
}
