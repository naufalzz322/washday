import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washday/app/app.dart';
import 'package:washday/data/clock.dart';

/// Renders the real app's launch frames so the splash handoff can be checked.
void main() {
  setUpAll(() async {
    final fontLoader = FontLoader('InterTight')
      ..addFont(rootBundle.load('assets/fonts/InterTight-Variable.ttf'));
    await fontLoader.load();
  });

  testWidgets('app launch frames', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          washdayClockProvider.overrideWithValue(() => DateTime(2026, 10, 14)),
        ],
        child: const WashdayApp(splashWaitsForFirstFrame: false),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(WashdayApp),
      matchesGoldenFile('launch_0.png'),
    );

    await tester.pump(const Duration(milliseconds: 900));
    await expectLater(
      find.byType(WashdayApp),
      matchesGoldenFile('launch_900.png'),
    );

    await tester.pump(const Duration(milliseconds: 1500));
    await expectLater(
      find.byType(WashdayApp),
      matchesGoldenFile('launch_2400.png'),
    );

    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(WashdayApp),
      matchesGoldenFile('launch_3000.png'),
    );
  });
}
