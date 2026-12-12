import 'dart:async';
import 'dart:convert';
import 'package:ludo_lovers/features/game/presentation/widgets/beveled_3d_dice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'package:ludo_lovers/src/game/domain/match_configuration.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/ai/seeded_ludo_ai.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';
import 'wait_for_board_artwork.dart';
import 'navigation_readiness.dart';

/// Native scenarios remain independently bounded while widget tests run all.
enum LocalModeNavigationCase {
  localTwo,
  localThree,
  classicTwo,
  quickThree,
  teamUpFour,
  rememberedAiDifficulty;

  (MatchMode, int)? get fixture => switch (this) {
        localTwo => (MatchMode.compatibility, 2),
        localThree => (MatchMode.compatibility, 3),
        classicTwo => (MatchMode.classic, 2),
        quickThree => (MatchMode.quick, 3),
        teamUpFour => (MatchMode.teamUp, 4),
        rememberedAiDifficulty => null,
      };
}

/// Shared by fast widget regression and installed Android/iOS smoke tests.
Future<void> verifyLocalModeNavigation(
  WidgetTester tester, {
  Future<void> Function(String)? capture,
  void Function(String)? trace,
  LocalModeNavigationCase? testCase,
}) async {
  final clock = Stopwatch()..start();
  var scenario = 'lobby';
  void mark(String phase, String outcome, {int? durationMs}) {
    final line = 'LUDO_MODE_STAGE ${jsonEncode({
          'scenario': scenario,
          'phase': phase,
          'outcome': outcome,
          'elapsedMs': clock.elapsedMilliseconds,
          if (durationMs != null) 'durationMs': durationMs,
        })}';
    if (trace == null) {
      debugPrintSynchronously(line);
    } else {
      trace(line);
    }
  }

  Future<T> stage<T>(String phase, Future<T> Function() action) async {
    final started = clock.elapsedMilliseconds;
    mark(phase, 'begin');
    try {
      final result = await action();
      mark(phase, 'complete', durationMs: clock.elapsedMilliseconds - started);
      return result;
    } catch (_) {
      mark(phase, 'failed', durationMs: clock.elapsedMilliseconds - started);
      rethrow;
    }
  }

  final navigation = NavigationReadiness();
  Future<void> settled() => navigation.wait(tester);
  Future<void> tap(Key key) => stage('tap:$key', () async {
        final target = find.byKey(key);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await settled();
        expect(tester.takeException(), isNull);
      });

  Future<void> leave() async {
    await tap(const Key('exit_match'));
    await tap(const Key('confirm_leave_match'));
  }

  await tester.pumpWidget(
    Builder(
      builder: (context) {
        final app = const LudoLoversApp().build(context) as MaterialApp;
        return MaterialApp(
          theme: app.theme,
          navigatorObservers: [navigation],
          debugShowCheckedModeBanner: false,
          home: const HomeScreen(allowInternalModes: false),
        );
      },
    ),
  );
  await settled();
  final cases = testCase == null ? LocalModeNavigationCase.values : [testCase];
  for (final fixture in cases.map((entry) => entry.fixture).nonNulls) {
    scenario = '${fixture.$1.name}/${fixture.$2}';
    mark('case', 'begin');
    await tap(const Key('open_mode_selection'));
    final button = find.byKey(Key('mode_${fixture.$1.name}'));
    await tester.scrollUntilVisible(
      button,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await settled();
    await tester.tap(button);
    await settled();
    if (fixture.$2 != 4) {
      await tap(const Key('mode_player_count'));
      await tester.tap(find.text('${fixture.$2} players').last);
      await settled();
    }
    final start = find.byKey(const Key('start_local_match'));
    await tester.scrollUntilVisible(
      start,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await settled();
    await tester.tap(start);
    await settled();
    expect(find.byKey(const Key('board_artwork')), findsOneWidget);
    await stage('board_ready', () => waitForBoardArtwork(tester));
    expect(find.byKey(const Key('roll_dice')), findsOneWidget);
    final initial =
        (await stage('load_initial_save', const SavedMatchStore().load))!;
    expect(initial.game.configuration.mode, fixture.$1);
    await stage('capture', () async {
      await capture?.call(
        fixture.$1 == MatchMode.compatibility
            ? 'native-local-${fixture.$2}-match'
            : 'native-${initial.game.configuration.id}-match',
      );
    });
    expect(initial.game.configuration.activePlayers, hasLength(fixture.$2));
    expect(
      initial.aiPlayers,
      isEmpty,
      reason: 'Local acceptance seats are human',
    );
    if (fixture.$1 == MatchMode.compatibility) {
      expect(initial.game.ruleProfile, LudoRuleProfile.currentV1);
    }
    expect(
      initial.game.configuration.version,
      fixture.$1 == MatchMode.compatibility ? 2 : 1,
    );
    await tap(const Key('roll_dice'));
    await stage('roll_resolution', () async {
      final deadline =
          tester.binding.clock.fromNowBy(const Duration(seconds: 10));
      while (tester.binding.clock.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 16));
        final die = tester
            .widget<LuxuryDiceButton>(find.byKey(const Key('animated_dice')));
        final saved = await const SavedMatchStore().load();
        if (die.canRoll &&
            die.isWaitingForRoll &&
            saved != null &&
            saved.game.stateVersion > initial.game.stateVersion) {
          return;
        }
      }
      throw TimeoutException(
        'Accepted roll did not resolve to human input readiness',
      );
    });
    expect(tester.takeException(), isNull);
    final rolled = (await const SavedMatchStore().load())!;
    expect(
      rolled.game.stateVersion,
      greaterThan(initial.game.stateVersion),
      reason: 'The roll must reach authoritative state before restart',
    );
    await tap(const Key('more_button'));
    await tester.tap(find.text('Restart match'));
    await settled();
    await stage('confirm_restart', () async {
      await tester.tap(find.text('RESTART'));
      await settled();
    });
    expect((await const SavedMatchStore().load())!.game.stateVersion, 0);
    await leave();
    await tester.pageBack(); // setup -> mode selection
    await settled();
    await tester.pageBack(); // mode selection -> Home, refresh save
    await settled();
    expect(find.byKey(const Key('resume_saved_match')), findsOneWidget);
    await tap(const Key('resume_saved_match'));
    expect(find.byType(MatchScreen), findsOneWidget);
    await stage('board_ready', () => waitForBoardArtwork(tester));
    expect(
      (await const SavedMatchStore().load())!.game.configuration.mode,
      fixture.$1,
    );
    expect(
      (await const SavedMatchStore().load())!.game.configuration.activePlayers,
      hasLength(fixture.$2),
    );
    await leave(); // resume -> Home
    expect(find.byKey(const Key('open_mode_selection')), findsOneWidget);
    mark('case', 'complete');
  }
  if (cases.contains(LocalModeNavigationCase.rememberedAiDifficulty)) {
    scenario = 'remembered-ai-difficulty';
    mark('case', 'begin');
    // Re-enter a fresh setup to prove preference restoration through the live UI.
    await tap(const Key('open_mode_selection'));
    await tap(const Key('mode_compatibility'));
    final difficulty = find.byKey(const Key('ai_difficulty'));
    await tester.scrollUntilVisible(
      difficulty,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await settled();
    await tester.tap(difficulty);
    await settled();
    await tester.tap(find.text('HARD').last);
    await settled();
    await tap(const Key('start_ai_match'));
    await waitForBoardArtwork(tester);
    expect(
      tester.widget<MatchScreen>(find.byType(MatchScreen)).aiDifficulty,
      LudoAiDifficulty.hard,
    );
    expect(
      (await const SavedMatchStore().load())!.aiDifficulty,
      LudoAiDifficulty.hard,
    );
    await leave();
    await tester.pageBack();
    await settled();
    await tap(const Key('mode_compatibility'));
    await tester.scrollUntilVisible(
      difficulty,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await settled();
    expect(
      tester.widget<DropdownButton<LudoAiDifficulty>>(difficulty).value,
      LudoAiDifficulty.hard,
    );
    await stage('capture', () async {
      await capture?.call('native-preferred-ai-difficulty-setup');
    });
    mark('case', 'complete');
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  expect(tester.takeException(), isNull);
}
