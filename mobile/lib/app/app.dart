import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/splash_screen.dart';
import 'router.dart';
import 'theme.dart';

class WashdayApp extends StatefulWidget {
  const WashdayApp({
    super.key,
    this.showSplash = true,
    this.splashWaitsForFirstFrame = true,
  });

  /// Whether the launch animation plays before the first screen.
  ///
  /// Widget tests set this to false so they land straight on a screen.
  final bool showSplash;

  /// Whether the splash waits for the engine to confirm the first frame is on
  /// screen. Tests turn this off so the intro clock follows pumped time.
  final bool splashWaitsForFirstFrame;

  @override
  State<WashdayApp> createState() => _WashdayAppState();
}

class _WashdayAppState extends State<WashdayApp> {
  late final GoRouter _router = buildWashdayRouter();

  /// The splash covers the app until its intro is done.
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Washday',
      debugShowCheckedModeBanner: false,
      theme: buildWashdayTheme(),
      scrollBehavior: const _WashdayScrollBehavior(),
      routerConfig: _router,
      builder: (context, child) {
        final app = child ?? const SizedBox.shrink();
        if (!widget.showSplash || _splashDone) return app;

        // The first screen builds underneath so it is ready when the splash
        // lifts, but it takes no taps while the splash is up.
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(ignoring: true, child: app),
            WashdaySplashScreen(
              waitForFirstFrame: widget.splashWaitsForFirstFrame,
              onFinished: () => setState(() => _splashDone = true),
            ),
          ],
        );
      },
    );
  }
}

/// Lets the local web preview drag-scroll with a mouse, so pull-to-refresh
/// can be reviewed the same way it is used on a phone.
class _WashdayScrollBehavior extends MaterialScrollBehavior {
  const _WashdayScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
  };
}
