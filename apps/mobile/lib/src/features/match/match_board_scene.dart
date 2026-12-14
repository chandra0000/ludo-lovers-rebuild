import 'package:flutter/material.dart';

import '../../../features/game/presentation/widgets/cached_ludo_board.dart';
import '../../game/domain/ludo_game.dart';
import '../../game/domain/player_color.dart';
import '../../game/presentation/shake_feedback_wrapper.dart';
import 'match_animation_lifecycle.dart';
import 'match_board_focus_frame.dart';
import 'match_safe_star_layer.dart';
import 'match_pawn_layer.dart';
import 'match_landing_celebration.dart';
import 'match_destination_preview.dart';
import 'match_move_presentation_plan.dart';

/// Read-only projection captured for each animation tick, not cached at build.
class MatchBoardFrame {
  const MatchBoardFrame({
    required this.game,
    required this.captureShake,
    required this.isTurnResolutionPending,
    required this.reduceMotion,
    required this.lastLandingPlan,
    required this.landingSequence,
    required this.selectedPawnIndex,
  });
  final LudoGame game;
  final double captureShake;
  final bool isTurnResolutionPending;
  final bool reduceMotion;
  final MatchMovePresentationPlan? lastLandingPlan;
  final int landingSequence;
  final int? selectedPawnIndex;
}

/// Renders the approved board and overlays; the parent owns every lifecycle.
class MatchBoardScene extends StatelessWidget {
  const MatchBoardScene({
    super.key,
    required this.image,
    required this.canvasScale,
    required this.animation,
    required this.animations,
    required this.readFrame,
    required this.aiPlayers,
    required this.shakeKeys,
    required this.onReadinessChanged,
    required this.onMove,
    required this.onInvalidMove,
  });
  final ImageProvider image;
  final double canvasScale;
  final Listenable animation;
  final MatchAnimationLifecycle animations;
  final MatchBoardFrame Function() readFrame;
  final Set<PlayerColor> aiPlayers;
  final Map<String, GlobalKey<ShakeFeedbackWrapperState>> shakeKeys;
  final ValueChanged<bool> onReadinessChanged;
  final ValueChanged<int> onMove;
  final ValueChanged<int> onInvalidMove;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: animation,
        builder: (context, _) => _buildFrame(context, readFrame()),
      );

  Widget _buildFrame(BuildContext context, MatchBoardFrame frame) =>
      Transform.translate(
        offset: Offset(frame.captureShake, 0),
        child: CachedLudoBoard(
          image: image,
          onReadinessChanged: onReadinessChanged,
          canvasScale: canvasScale,
          overlays: [
            const MatchBoardFocusFrame(),
            const MatchSafeStarLayer(),
            Positioned.fill(
              child: MatchPawnLayer(
                game: frame.game,
                animations: animations,
                canvasScale: canvasScale,
                isTurnResolutionPending: frame.isTurnResolutionPending,
                aiPlayers: aiPlayers,
                shakeKeys: shakeKeys,
                reduceMotion: frame.reduceMotion,
                lastLandingPlan: frame.lastLandingPlan,
                landingSequence: frame.landingSequence,
                onMove: onMove,
                onInvalidMove: onInvalidMove,
              ),
            ),
            if (frame.landingSequence > 0 && frame.lastLandingPlan != null)
              MatchLandingCelebration(
                key: ValueKey(frame.landingSequence),
                plan: frame.lastLandingPlan!,
              ),
            if (frame.lastLandingPlan?.feedback case final String message)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(
                        'event-${frame.landingSequence}',
                      ),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(
                        milliseconds: 1500,
                      ),
                      builder: (context, progress, child) => Opacity(
                        opacity: 1 -
                            ((progress - .8) * 5).clamp(0.0, 1.0).toDouble(),
                        child: child,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xDD211A0D),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 16,
                          ),
                          child: Text(message),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (frame.selectedPawnIndex != null)
              MatchDestinationPreview(
                game: frame.game,
                selectedPawnIndex: frame.selectedPawnIndex!,
                animation: animations.preview,
              ),
          ],
        ),
      );
}
