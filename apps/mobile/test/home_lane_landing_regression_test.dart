import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'package:ludo_lovers/src/game/domain/board_geometry.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';

import 'support/wait_for_board_artwork.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final color in PlayerColor.turnOrder) {
    testWidgets('first home-lane landing completes for ${color.name}', (
      tester,
    ) async {
      final snapshots = <SavedMatch>[];
      var extraRolls = 0;
      final accepted = LudoGame.fromProgress(
        activePlayer: color,
        pawnProgress: {
          color: [BoardGeometry.playerTrackLength - 1, -1, -1, -1],
        },
      ).roll(1, commandId: 'accepted-home-entry');
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: MatchScreen(
            initialGame: accepted,
            rollDice: () {
              extraRolls++;
              return 1;
            },
            saveMatch: (snapshot) async {
              snapshots.add(snapshot);
            },
          ),
        ),
      );
      await waitForBoardArtwork(tester);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
      expect(
        extraRolls,
        0,
        reason: 'The restored die is already authoritative',
      );
      expect(snapshots, isNotEmpty);
      final game = snapshots.last.game;
      expect(
        game.players.singleWhere((p) => p.color == color).pawnProgress,
        [BoardGeometry.playerTrackLength, -1, -1, -1],
      );
      expect(game.stateVersion, 2);
      expect(game.diceValue, isNull);
      expect(game.activePlayer, color.next);
      expect(game.winner, isNull);
      final status = tester.widget<Text>(
        find.byKey(const Key('match_action_instruction')),
      );
      expect(status.data, startsWith('Roll dice'));
    });
  }
}
