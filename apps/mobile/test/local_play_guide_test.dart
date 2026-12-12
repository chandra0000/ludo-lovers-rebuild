import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/help/local_play_guide_screen.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/app.dart';

import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadSdkFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('mode guide metadata uses the exact profile used to start a match', () {
    for (final definition in ModeRegistry.definitions) {
      final game = ModeRegistry.create(
        definition.mode,
        playerCount: definition.playerCounts.first,
        allowInternal: true,
      );
      expect(game.ruleProfile, definition.ruleProfile);
    }
  });

  for (final size in [
    const Size(320, 640),
    const Size(360, 800),
    const Size(393, 873),
    const Size(430, 932),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('home to help and back at $size, text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          RepaintBoundary(
            key: const Key('help_capture'),
            child: Builder(
              builder: (context) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme:
                    (const LudoLoversApp().build(context) as MaterialApp).theme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(top: 24, bottom: 24),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child!,
                ),
                home: const HomeScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final help = find.byKey(const Key('open_play_guide'));
        await tester.ensureVisible(help);
        await tester.pumpAndSettle();
        expect(tester.getSize(help).height, greaterThanOrEqualTo(48));
        await tester.tap(help);
        await tester.pumpAndSettle();
        expect(find.byType(LocalPlayGuideScreen), findsOneWidget);
        expect(find.text('Ready to play?'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await captureArtifact(
          tester,
          'help-${size.width.toInt()}x${size.height.toInt()}-${(scale * 100).toInt()}',
          key: const Key('help_capture'),
        );
        await tester.scrollUntilVisible(
          find.text('Comfort and local interactions'),
          300,
          scrollable: find.descendant(
            of: find.byKey(const Key('local_play_guide')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(LocalPlayGuideScreen), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    }
  }
}
