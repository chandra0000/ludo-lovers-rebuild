import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/match/match_command_controller.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'package:ludo_lovers/src/game/application/match_session.dart';
import 'package:ludo_lovers/src/game/domain/ai/seeded_ludo_ai.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

import 'support/wait_for_board_artwork.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final mode in ModeRegistry.definitions) {
    for (final count in mode.playerCounts) {
      for (final movable in [false, true]) {
        testWidgets(
            '${mode.mode.name}/$count pending AI ${movable ? 'move' : 'pass'} survives pause/resume exactly once',
            (tester) async {
          tester.binding
              .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            tester.binding
                .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await tester.pump();
          });
          final initial = ModeRegistry.create(mode.mode, playerCount: count);
          final pending = LudoGame.fromProgress(
            activePlayer: PlayerColor.orange,
            configuration: initial.configuration,
            ruleProfile: initial.ruleProfile,
            pawnProgress: {
              PlayerColor.orange: movable ? [0, 10, -1, -1] : [-1, -1, -1, -1],
            },
          ).roll(3, commandId: 'accepted-before-interruption');
          await const SavedMatchStore().save(
            SavedMatch(
              game: pending,
              aiPlayers: {PlayerColor.orange},
              aiSeed: 17,
              aiDifficulty: LudoAiDifficulty.hard,
            ),
          );
          final restored = (await const SavedMatchStore().load())!;
          final expected = MatchCommandController(
            MatchSession.local(
              matchId: 'expected-recovery',
              game: restored.game,
            ),
          );
          addTearDown(expected.dispose);
          final pawn = const SeededLudoAi().choosePawn(
            expected.game,
            seed: restored.aiSeed ^ expected.game.stateVersion,
            difficulty: restored.aiDifficulty,
          );
          expect(
            expected
                .execute(
                  pawn == null
                      ? expected.buildPass()
                      : expected.buildMove(pawn),
                )
                .accepted,
            isTrue,
          );
          final snapshots = <SavedMatch>[];
          var humanRolls = 0;
          await tester.pumpWidget(
            MaterialApp(
              home: MatchScreen(
                initialGame: restored.game,
                aiPlayers: restored.aiPlayers,
                aiSeed: restored.aiSeed,
                aiDifficulty: restored.aiDifficulty,
                profiles: restored.profiles,
                rollDice: () {
                  humanRolls++;
                  return 1;
                },
                saveMatch: (s) async {
                  snapshots.add(s);
                },
              ),
            ),
          );
          await waitForBoardArtwork(tester);
          tester.binding
              .handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await tester.pump(const Duration(seconds: 2));
          expect(snapshots.last.game.stateVersion, 1);
          tester.binding
              .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          for (var frame = 0; frame < 20; frame++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          for (var cycle = 0; cycle < 3; cycle++) {
            tester.binding
                .handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await tester.pump(const Duration(milliseconds: 50));
            tester.binding
                .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(humanRolls, 0);
          expect(snapshots.last.game.toSnapshot(), expected.game.toSnapshot());
          expect(snapshots.last.game.stateVersion, 2);
          expect(
            snapshots.last.game.activePlayer,
            initial.configuration.activePlayers[1],
          );
          expect(
            snapshots.every(
              (s) => s.aiSeed == 17 && s.aiDifficulty == LudoAiDifficulty.hard,
            ),
            isTrue,
          );
          expect(snapshots.last.game.appliedCommandIds.toSet(), hasLength(2));
        });
      }
    }
  }
}
