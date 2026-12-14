import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';

void main() {
  const label =
      String.fromEnvironment('UX_CAPTURE_LABEL', defaultValue: 'after');
  const boundary = Key('navigation_capture');
  setUpAll(loadSdkFonts);
  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(393, 873),
    Size(430, 932),
  ]) {
    testWidgets('capture lobby and quick start at $size', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const RepaintBoundary(key: boundary, child: LudoLoversApp()),
      );
      await tester.pumpAndSettle();
      final dimensions = '${size.width.toInt()}x${size.height.toInt()}';
      await captureArtifact(
        tester,
        'ux-$label-home-$dimensions',
        key: boundary,
      );
      // This test captures the real tutorial widget independently of its entry
      // point. The interaction suite verifies the actual lobby route separately.
      unawaited(
        Navigator.of(tester.element(find.byType(HomeScreen))).push<void>(
          MaterialPageRoute<void>(
            builder: (routeContext) => OnboardingScreen(
              onComplete: () => Navigator.of(routeContext).pop(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var step = 1; step <= 3; step++) {
        await captureArtifact(
          tester,
          'ux-$label-guide-$step-$dimensions',
          key: boundary,
        );
        expect(tester.takeException(), isNull);
        if (step < 3) {
          await tester.tap(find.byKey(const Key('onboarding_next')));
          await tester.pumpAndSettle();
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
