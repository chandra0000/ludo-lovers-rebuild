import 'package:riverpod/riverpod.dart';

import '../../game/application/match_session.dart';
import '../../game/domain/ludo_game.dart';
import '../../game/domain/player_color.dart';

enum MatchTurnPhase {
  awaitingRoll,
  rolling,
  evaluatingMoves,
  noMovesPass,
  awaitingBoardTap,
  animatingPawn,
  resolveTileEvent,
  checkVictory,
  nextTurn,
  completed,
}

/// Immutable presentation state over the sole authoritative MatchSession.
class MatchTurnPresentationState {
  const MatchTurnPresentationState(
    this.session,
    this.phase,
    this.presentedPlayer,
  );
  final MatchSession session;
  final MatchTurnPhase phase;
  final PlayerColor presentedPlayer;
  bool get isInputLocked =>
      phase != MatchTurnPhase.awaitingRoll &&
      phase != MatchTurnPhase.awaitingBoardTap;
}

/// Riverpod-compatible coordinator; all rule decisions stay in MatchSession.
/// Timers/tickers live in the existing lifecycle-safe presentation controllers.
class MatchTurnPresenter extends StateNotifier<MatchTurnPresentationState> {
  MatchTurnPresenter(MatchSession session)
      : super(
          MatchTurnPresentationState(
            session,
            _restoredPhase(session),
            session.game.activePlayer,
          ),
        );

  static MatchTurnPhase _restoredPhase(MatchSession s) => s.game.winner != null
      ? MatchTurnPhase.completed
      : s.game.diceValue == null
          ? MatchTurnPhase.awaitingRoll
          : MatchTurnPhase.evaluatingMoves;

  MatchTurnPresentationState get snapshot => state;
  MatchSession get session => state.session;

  void _phase(MatchTurnPhase phase, [PlayerColor? player]) {
    state = MatchTurnPresentationState(
      session,
      phase,
      player ?? state.presentedPlayer,
    );
  }

  MatchCommandResult execute(MatchCommand command) {
    final result = session.execute(command);
    if (!result.accepted) return result;
    final rolls = result.events.whereType<DiceRolled>();
    final moves = result.events.whereType<PawnMoved>();
    state = MatchTurnPresentationState(
      result.session,
      rolls.isNotEmpty
          ? MatchTurnPhase.rolling
          : moves.isNotEmpty
              ? MatchTurnPhase.animatingPawn
              : MatchTurnPhase.nextTurn,
      rolls.isNotEmpty ? rolls.first.player : state.presentedPlayer,
    );
    return result;
  }

  /// Returns an equivalent automatic choice, never independently legalizes it.
  int? settleDice() {
    _phase(MatchTurnPhase.evaluatingMoves);
    final game = session.game;
    if (game.diceValue == null) {
      completeMovement();
      return null;
    }
    final legal = game.legalPawnIndices();
    if (legal.isEmpty) {
      _phase(MatchTurnPhase.noMovesPass);
      return null;
    }
    _phase(MatchTurnPhase.awaitingBoardTap);
    if (legal.length == 1) return legal.single;
    if (game.diceValue == 6 &&
        legal.every((i) => game.currentPlayer.pawnProgress[i] == -1)) {
      return legal.first;
    }
    return null;
  }

  void completeMovement() {
    _phase(MatchTurnPhase.resolveTileEvent);
    _phase(MatchTurnPhase.checkVictory);
    if (session.game.winner != null) {
      _phase(MatchTurnPhase.completed, session.game.winner);
    } else {
      _phase(MatchTurnPhase.nextTurn, session.game.activePlayer);
      _phase(MatchTurnPhase.awaitingRoll);
    }
  }

  void reset(MatchSession session) {
    state = MatchTurnPresentationState(
      session,
      _restoredPhase(session),
      session.game.activePlayer,
    );
  }
}
