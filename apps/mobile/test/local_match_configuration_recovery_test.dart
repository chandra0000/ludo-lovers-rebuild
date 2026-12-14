import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'package:ludo_lovers/src/game/domain/ai/seeded_ludo_ai.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';

import 'support/wait_for_board_artwork.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final mode in ModeRegistry.definitions) {
    for (final count in mode.playerCounts) {
      testWidgets(
          '${mode.mode.name}/$count retains live AI configuration in every save after parent rebuild',
          (tester) async {
        final game = ModeRegistry.create(mode.mode, playerCount: count);
        final bots = game.configuration.activePlayers.skip(1).toSet();
        final snapshots = <SavedMatch>[];
        Widget match(int seed, LudoAiDifficulty difficulty) => MaterialApp(
              home: MatchScreen(
                key: const Key('same-local-match'),
                initialGame: game,
                aiPlayers: bots,
                aiSeed: seed,
                aiDifficulty: difficulty,
                rollDice: () => 6,
                saveMatch: (snapshot) async => snapshots.add(snapshot),
              ),
            );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
        await tester.pumpWidget(match(17, LudoAiDifficulty.hard));
        await waitForBoardArtwork(tester);
        await tester.pumpWidget(match(99, LudoAiDifficulty.easy));
        await tester.tap(find.byKey(const Key('roll_dice')));
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(snapshots, isNotEmpty);
        expect(snapshots.last.game.stateVersion, 2);
        for (final snapshot in snapshots) {
          expect(
            [snapshot.aiSeed, snapshot.aiDifficulty],
            [17, LudoAiDifficulty.hard],
          );
          expect(snapshot.aiPlayers, bots);
          expect(
            snapshot.game.configuration.toJson(),
            game.configuration.toJson(),
          );
          expect(snapshot.game.ruleProfile, game.ruleProfile);
        }
        final restored = SavedMatch.decode(snapshots.last.encode());
        expect(restored.encode(), snapshots.last.encode());
        expect(restored.game.activePlayer, PlayerColor.orange);
        expect(restored.game.players.first.pawnProgress, [0, -1, -1, -1]);
      });
    }
  }
}
