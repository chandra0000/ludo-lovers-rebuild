import 'package:flutter/material.dart';

import '../../game/domain/ludo_game.dart';
import '../../game/domain/match_player_profile.dart';
import '../../game/domain/player_color.dart';
import '../../game/domain/team_up_policy.dart';
import '../../theme/app_typography.dart';

/// Projects authoritative state and presentation progress into existing labels.
/// It never executes commands, schedules turns or changes match state.
class MatchStatusPresentation {
  const MatchStatusPresentation({
    required this.game,
    required this.profiles,
    required this.presentedPlayer,
    required this.aiPlayers,
    required this.sceneReady,
    required this.movementBusy,
    required this.diceBusy,
    required this.resolutionPending,
    required this.movingPlayer,
  });
  final LudoGame game;
  final List<MatchPlayerProfile> profiles;
  final PlayerColor presentedPlayer;
  final Set<PlayerColor> aiPlayers;
  final bool sceneReady;
  final bool movementBusy;
  final bool diceBusy;
  final bool resolutionPending;
  final PlayerColor? movingPlayer;

  MatchPlayerProfile _profileFor(PlayerColor color) =>
      profiles.singleWhere((p) => p.color == color);

  String get statusText {
    if (game.winner != null && !movementBusy) {
      final winner = _profileFor(game.winner!);
      final label = winner.displayName == winner.color.name.toUpperCase()
          ? winner.displayName
          : '${winner.displayName} (${winner.color.name.toUpperCase()})';
      if (game.winningTeam != null) {
        return 'TEAM ${game.winningTeam!.name.toUpperCase()} WINS · ${winner.displayName}';
      }
      return '$label WINS';
    }
    if (game.configuration.isTeamUp) {
      final name = _profileFor(presentedPlayer).displayName;
      return '$name · TEAM ${TeamUpPolicy.teamFor(game.activePlayer).name.toUpperCase()}';
    }
    return aiPlayers.contains(presentedPlayer)
        ? '${presentedPlayer.name.toUpperCase()} · AI TURN'
        : '${presentedPlayer.name.toUpperCase()} · YOUR TURN';
  }

  String get actionInstruction {
    if (!sceneReady) return 'Preparing the board';
    if (movementBusy) return 'Pawn moving';
    if (game.winner != null) return 'Match finished';
    if (diceBusy) return 'Rolling dice';
    if (resolutionPending) {
      return game.legalPawnIndices().isEmpty ? 'No moves' : 'Pawn moving';
    }
    if (aiPlayers.contains(game.activePlayer)) return 'AI thinking';
    return game.diceValue == null ? 'Roll dice' : 'Choose a pawn';
  }

  String get semanticLabel =>
      sceneReady ? '$statusText. $actionInstruction' : 'Preparing the board';
  String get visibleText => !sceneReady
      ? 'Preparing board'
      : game.winner != null && !movementBusy
          ? statusText
          : '$actionInstruction · ${_profileFor(movementBusy && movingPlayer != null ? movingPlayer! : presentedPlayer).displayName}';
}

class MatchStatusLabel extends StatelessWidget {
  const MatchStatusLabel({super.key, required this.presentation});
  final MatchStatusPresentation presentation;
  @override
  Widget build(BuildContext context) => Semantics(
        key: const Key('turn_status'),
        liveRegion: true,
        label: presentation.semanticLabel,
        child: Center(
          child: Text(
            presentation.visibleText,
            key: const Key('match_action_instruction'),
            textAlign: TextAlign.center,
            style: AppTypography.status,
          ),
        ),
      );
}
