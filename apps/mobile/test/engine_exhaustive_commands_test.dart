import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/game/application/match_session.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/match_configuration.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/game/domain/team_up_policy.dart';

void main() {
  for (final mode in MatchMode.values) {
    for (final count in ModeRegistry.definition(mode).playerCounts) {
      test(
          '${mode.name}/$count: adversarial commands in every turn phase and restore',
          () {
        final initial = ModeRegistry.create(mode, playerCount: count);
        final winner = initial.configuration.activePlayers.first;
        final target = initial.configuration.finishTarget;
        final terminal = LudoGame.fromProgress(
          activePlayer: winner,
          configuration: initial.configuration,
          ruleProfile: initial.ruleProfile,
          pawnProgress: {
            winner: [
              for (var i = 0; i < 4; i++)
                i < target - 1
                    ? 56
                    : i == target - 1
                        ? 55
                        : -1,
            ],
            if (initial.configuration.isTeamUp)
              TeamUpPolicy.teammate(winner): [56, 56, 56, 56],
          },
        ).roll(1).movePawn(target - 1);
        expect(terminal.winner, winner);
        final rolled = initial.roll(6, commandId: 'accepted-roll');
        for (final state in [initial, initial.roll(1), rolled, terminal]) {
          for (final restore in [false, true]) {
            final game = restore
                ? LudoGame.decodeSnapshot(state.encodeSnapshot())
                : state;
            final session =
                MatchSession.local(matchId: 'adversarial', game: game);
            final actor = session.actorFor(game.activePlayer);
            final snapshot = game.encodeSnapshot();
            void reject(
              MatchCommand command,
              MatchCommandRejectionReason reason,
            ) {
              final result = session.execute(command);
              expect(result.accepted, isFalse);
              expect(result.rejectionReason, reason);
              expect(result.session, same(session));
              expect(result.events, isEmpty);
              expect(game.encodeSnapshot(), snapshot);
            }

            for (var kind = 0; kind < 3; kind++) {
              MatchCommand command({
                String match = 'adversarial',
                String? who,
                int? version,
                String id = 'new-command',
              }) =>
                  switch (kind) {
                    0 => RollDiceCommand(
                        matchId: match,
                        actorId: who ?? actor,
                        expectedStateVersion: version ?? game.stateVersion,
                        commandId: id,
                        value: 6,
                      ),
                    1 => MovePawnCommand(
                        matchId: match,
                        actorId: who ?? actor,
                        expectedStateVersion: version ?? game.stateVersion,
                        commandId: id,
                        pawnIndex: 0,
                      ),
                    _ => PassTurnCommand(
                        matchId: match,
                        actorId: who ?? actor,
                        expectedStateVersion: version ?? game.stateVersion,
                        commandId: id,
                      ),
                  };
              reject(
                command(match: 'other-match'),
                MatchCommandRejectionReason.wrongMatch,
              );
              reject(
                command(id: ' \t '),
                MatchCommandRejectionReason.invalidCommand,
              );
              reject(
                command(version: game.stateVersion - 1),
                MatchCommandRejectionReason.staleState,
              );
              reject(
                command(version: game.stateVersion + 1),
                MatchCommandRejectionReason.staleState,
              );
              for (final wrong in [
                '',
                'intruder',
                ...session.actorIds.values.where((v) => v != actor),
              ]) {
                reject(
                  command(who: wrong),
                  MatchCommandRejectionReason.wrongActor,
                );
              }
              if (game.appliedCommandIds.contains('accepted-roll')) {
                // Receipt identity wins even if the retry changes command type.
                reject(
                  command(id: 'accepted-roll'),
                  MatchCommandRejectionReason.duplicateCommand,
                );
              }
              if (game.winner != null) {
                reject(command(), MatchCommandRejectionReason.gameFinished);
              }
            }
            if (game.winner != null) continue;
            if (game.diceValue == null) {
              for (final invalid in [-1, 0, 7, 2147483647]) {
                reject(
                  RollDiceCommand(
                    matchId: session.matchId,
                    actorId: actor,
                    expectedStateVersion: game.stateVersion,
                    commandId: 'invalid-die',
                    value: invalid,
                  ),
                  MatchCommandRejectionReason.invalidDice,
                );
              }
              reject(
                MovePawnCommand(
                  matchId: session.matchId,
                  actorId: actor,
                  expectedStateVersion: game.stateVersion,
                  commandId: 'early',
                  pawnIndex: 0,
                ),
                MatchCommandRejectionReason.noPendingRoll,
              );
            } else {
              reject(
                RollDiceCommand(
                  matchId: session.matchId,
                  actorId: actor,
                  expectedStateVersion: game.stateVersion,
                  commandId: 'overlap',
                  value: 6,
                ),
                MatchCommandRejectionReason.rollAlreadyPending,
              );
              for (final invalid in [-1, 4, 2147483647]) {
                reject(
                  MovePawnCommand(
                    matchId: session.matchId,
                    actorId: actor,
                    expectedStateVersion: game.stateVersion,
                    commandId: 'invalid-pawn',
                    pawnIndex: invalid,
                  ),
                  MatchCommandRejectionReason.illegalMove,
                );
              }
              if (!game.awaitingPass) {
                reject(
                  PassTurnCommand(
                    matchId: session.matchId,
                    actorId: actor,
                    expectedStateVersion: game.stateVersion,
                    commandId: 'illegal-pass',
                  ),
                  MatchCommandRejectionReason.passNotAllowed,
                );
              }
            }
          }
        }
      });
    }
  }
}
