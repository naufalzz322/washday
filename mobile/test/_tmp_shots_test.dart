import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:washday/app/router.dart';
import 'package:washday/app/theme.dart';

Widget _routerApp(GoRouter router) {
  return ProviderScope(
    child: MaterialApp.router(theme: buildWashdayTheme(), routerConfig: router),
  );
}

void main() {
  setUpAll(() async {
    final fontLoader = FontLoader('InterTight')
      ..addFont(rootBundle.load('assets/fonts/InterTight-Variable.ttf'));
    await fontLoader.load();
  });

  for (final width in <double>[360, 390, 430]) {
    testWidgets('shots $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = buildWashdayRouter();
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();

      router.go('/customer/vouchers');
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('shots/vouchers-$width.png'),
      );

      router.go('/customer/orders');
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('shots/orders-$width.png'),
      );
    });
  }
}
