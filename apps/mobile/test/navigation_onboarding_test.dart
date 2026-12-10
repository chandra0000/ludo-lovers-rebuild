import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/onboarding/onboarding_screen.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/player_name_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';

const capture = Key('navigation_capture');
Future<void> launch(WidgetTester tester) async {
  await tester
      .pumpWidget(const RepaintBoundary(key: capture, child: LudoLoversApp()));
  await tester.pumpAndSettle();
}

Future<void> openGuide(WidgetTester tester) async {
  final guide = find.byKey(const Key('open_onboarding_guide'));
  await tester.ensureVisible(guide);
  await tester.tap(guide);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadSdkFonts);
  testWidgets('repeated guide activation opens only one route', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await launch(tester);
    final action = tester
        .widget<OutlinedButton>(
          find.byKey(const Key('open_onboarding_guide')),
        )
        .onPressed!;
    action();
    action();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen, skipOffstage: false), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_back')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(393, 873),
    Size(430, 932),
  ]) {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets('guide safe navigation at $size and ${scale * 100}% text',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await launch(tester);
        expect(find.byType(OnboardingScreen), findsNothing);
        final play =
            tester.renderObject<RenderParagraph>(find.text('PLAY NOW'));
        final layout = TextPainter(
          text: play.text,
          textDirection: play.textDirection,
          textScaler: play.textScaler,
        )..layout(maxWidth: play.size.width);
        expect(layout.computeLineMetrics(), hasLength(1));
        layout.dispose();
        expect(
          tester.getRect(find.byKey(const Key('open_game_setup'))).bottom,
          lessThanOrEqualTo(size.height - 34),
        );
        final brand =
            tester.renderObject<RenderParagraph>(find.text('LUDO LOVERS'));
        for (final word in ['LUDO', 'LOVERS']) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: brand.text.style),
            textDirection: brand.textDirection,
            textScaler: brand.textScaler,
          )..layout();
          expect(painter.width, lessThanOrEqualTo(brand.size.width));
          painter.dispose();
        }
        if (scale == 2) {
          await captureArtifact(
            tester,
            'ux-after-home-large-${size.width.toInt()}x${size.height.toInt()}',
            key: capture,
          );
        }
        final lobby = tester.state(find.byType(HomeScreen));
        await openGuide(tester);
        expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);
        for (var step = 1; step <= 3; step++) {
          expect(tester.takeException(), isNull);
          final next = find.byKey(const Key('onboarding_next'));
          for (final key in [
            'onboarding_next',
            'onboarding_back',
            'skip_onboarding',
          ]) {
            final target = tester.getRect(find.byKey(Key(key)));
            expect(target.height, greaterThanOrEqualTo(48));
            expect(target.width, greaterThanOrEqualTo(48));
            expect(target.bottom, lessThanOrEqualTo(size.height - 34));
            expect(target.top, greaterThanOrEqualTo(44));
          }
          if (scale == 2) {
            await captureArtifact(
              tester,
              'ux-after-guide-$step-large-${size.width.toInt()}x${size.height.toInt()}',
              key: capture,
            );
          }
          await tester.tap(next);
          await tester.pumpAndSettle();
        }
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(tester.state(find.byType(HomeScreen)), same(lobby));
        expect(find.byKey(const Key('open_game_setup')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }
  }
  testWidgets('back skip replay and setup preserve lobby saves and names',
      (tester) async {
    final saved =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17)
            .encode();
    const names = '{"orange":"Élan","green":"Renée"}';
    SharedPreferences.setMockInitialValues({
      'saved_local_match_v1': saved,
      PlayerNamePreferences.storageKey: names,
      'unrelated_preference': 'keep',
    });
    await launch(tester);
    final lobby = tester.state(find.byType(HomeScreen));
    await openGuide(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.byKey(const Key('onboarding_back')));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(HomeScreen)), same(lobby));
    for (var replay = 0; replay < 2; replay++) {
      await openGuide(tester);
      await tester.tap(find.byKey(const Key('onboarding_next')));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_back')));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('skip_onboarding')));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(HomeScreen)), same(lobby));
    }
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('saved_local_match_v1'), saved);
    expect(preferences.getString(PlayerNamePreferences.storageKey), names);
    expect(preferences.getString('unrelated_preference'), 'keep');
    expect(preferences.getBool('onboarding_completed_v1'), isTrue);
    final play = find.byKey(const Key('open_game_setup'));
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start_local_match')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(HomeScreen)), same(lobby));
    await openGuide(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(HomeScreen)), same(lobby));
  });
  for (final throws in [false, true]) {
    testWidgets('recover ${throws ? 'thrown' : 'rejected'} completion write',
        (tester) async {
      var attempts = 0;
      var completions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onComplete: () => completions++,
            saveCompletion: () async {
              attempts++;
              if (attempts == 1) {
                if (throws) throw StateError('storage unavailable');
                return false;
              }
              return true;
            },
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('skip_onboarding')));
      await tester.pumpAndSettle();
      expect(find.text('TRY AGAIN'), findsOneWidget);
      expect(completions, 0);
      await tester.tap(find.byKey(const Key('onboarding_next')));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(completions, 1);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('pending completion is debounced and safe after disposal',
      (tester) async {
    final write = Completer<bool>();
    var attempts = 0;
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          onComplete: () => completions++,
          saveCompletion: () {
            attempts++;
            return write.future;
          },
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('skip_onboarding')));
    await tester.tap(find.byKey(const Key('skip_onboarding')));
    await tester.pump();
    expect(attempts, 1);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('onboarding_next')))
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    write.complete(true);
    await tester.pump();
    expect(completions, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'slow storage offers exit and reduced motion changes pages immediately',
      (tester) async {
    final write = Completer<bool>();
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: OnboardingScreen(
            onComplete: () => completions++,
            saveCompletion: () => write.future,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('onboarding_next')));
    await tester.pump();
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('skip_onboarding')));
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('TRY AGAIN'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_return_to_lobby')));
    await tester.pump();
    write.complete(true);
    await tester.pump();
    expect(completions, 1);
    expect(tester.takeException(), isNull);
  });
}
