import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/game/application/match_command_factory.dart';
import 'package:ludo_lovers/src/game/application/match_session.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';

void main() {
  test(
      'factory shares exact match actor/version metadata without mutating state',
      () {
    final session =
        MatchSession.local(matchId: 'factory', game: LudoGame.initial());
    final before = session.game.encodeSnapshot();
    final commands = [
      MatchCommandFactory.roll(
        session: session,
        player: PlayerColor.orange,
        commandId: 'roll',
        value: 6,
      ),
      MatchCommandFactory.move(
        session: session,
        player: PlayerColor.orange,
        commandId: 'move',
        pawnIndex: 2,
      ),
      MatchCommandFactory.pass(
        session: session,
        player: PlayerColor.orange,
        commandId: 'pass',
      ),
    ];
    for (final command in commands) {
      expect(command.matchId, session.matchId);
      expect(command.actorId, session.actorFor(PlayerColor.orange));
      expect(command.expectedStateVersion, 0);
    }
    expect((commands[0] as RollDiceCommand).value, 6);
    expect((commands[1] as MovePawnCommand).pawnIndex, 2);
    expect(session.game.encodeSnapshot(), before);
  });

  test('factory cannot grant authority or legalize a command', () {
    final session =
        MatchSession.local(matchId: 'factory', game: LudoGame.initial());
    final wrong = MatchCommandFactory.roll(
      session: session,
      player: PlayerColor.green,
      commandId: 'wrong',
      value: 6,
    );
    expect(
      session.execute(wrong).rejectionReason,
      MatchCommandRejectionReason.wrongActor,
    );
    final move = MatchCommandFactory.move(
      session: session,
      player: PlayerColor.orange,
      commandId: 'move',
      pawnIndex: 0,
    );
    expect(
      session.execute(move).rejectionReason,
      MatchCommandRejectionReason.noPendingRoll,
    );
    final roll = MatchCommandFactory.roll(
      session: session,
      player: PlayerColor.orange,
      commandId: 'roll',
      value: 6,
    );
    final accepted = session.execute(roll).session;
    expect(
      accepted.execute(roll).rejectionReason,
      MatchCommandRejectionReason.duplicateCommand,
    );
    expect(
      accepted.execute(move).rejectionReason,
      MatchCommandRejectionReason.staleState,
    );
  });
}
