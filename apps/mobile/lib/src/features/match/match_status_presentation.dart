import 'package:flutter/material.dart';

import '../../game/domain/ludo_game.dart';
import '../../game/domain/match_player_profile.dart';
import '../../game/domain/player_color.dart';
import '../../game/domain/team_up_policy.dart';
import '../../theme/app_typography.dart';

/// Read-only labels over authoritative state and transient presentation phases.
class MatchStatusPresentation {
  const MatchStatusPresentation({
    required this.game,
    required this.profiles,
    required this.aiPlayers,
    required this.presentedPlayer,
    required this.sceneReady,
    required this.moving,
    required this.rolling,
    required this.turnResolutionPending,
    required this.movingPlayer,
  });

  final LudoGame game;
  final List<MatchPlayerProfile> profiles;
  final Set<PlayerColor> aiPlayers;
  final PlayerColor presentedPlayer;
  final bool sceneReady;
  final bool moving;
  final bool rolling;
  final bool turnResolutionPending;
  final PlayerColor? movingPlayer;

  MatchPlayerProfile profileFor(PlayerColor color) =>
      profiles.singleWhere((profile) => profile.color == color);

  String get statusText {
    if (game.winner != null && !moving) {
      final winner = profileFor(game.winner!);
      final label = winner.displayName == winner.color.name.toUpperCase()
          ? winner.displayName
          : '${winner.displayName} (${winner.color.name.toUpperCase()})';
      if (game.winningTeam != null) {
        return 'TEAM ${game.winningTeam!.name.toUpperCase()} WINS · ${winner.displayName}';
      }
      return '$label WINS';
    }
    if (game.configuration.isTeamUp) {
      final name = profileFor(presentedPlayer).displayName;
      return '$name · TEAM ${TeamUpPolicy.teamFor(game.activePlayer).name.toUpperCase()}';
    }
    return aiPlayers.contains(presentedPlayer)
        ? '${presentedPlayer.name.toUpperCase()} · AI TURN'
        : '${presentedPlayer.name.toUpperCase()} · YOUR TURN';
  }

  String get actionInstruction {
    if (!sceneReady) return 'Preparing the board';
    if (moving) return 'Pawn moving';
    if (game.winner != null) return 'Match finished';
    if (rolling) return 'Rolling dice';
    if (turnResolutionPending) {
      return game.legalPawnIndices().isEmpty ? 'No moves' : 'Pawn moving';
    }
    if (aiPlayers.contains(game.activePlayer)) return 'AI thinking';
    return game.diceValue == null ? 'Roll dice' : 'Choose a pawn';
  }

  String get message => !sceneReady
      ? 'Preparing board'
      : game.winner != null && !moving
          ? statusText
          : '$actionInstruction · ${profileFor(moving && movingPlayer != null ? movingPlayer! : presentedPlayer).displayName}';
}

class MatchStatusView extends StatelessWidget {
  const MatchStatusView({super.key, required this.presentation});
  final MatchStatusPresentation presentation;

  @override
  Widget build(BuildContext context) => Semantics(
        key: const Key('turn_status'),
        liveRegion: true,
        label: presentation.sceneReady
            ? '${presentation.statusText}. ${presentation.actionInstruction}'
            : 'Preparing the board',
        child: Center(
          child: Text(
            presentation.message,
            key: const Key('match_action_instruction'),
            textAlign: TextAlign.center,
            style: AppTypography.status,
          ),
        ),
      );
}
