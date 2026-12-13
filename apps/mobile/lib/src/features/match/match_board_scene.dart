import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../features/game/presentation/widgets/cached_ludo_board.dart';
import '../../game/domain/ludo_game.dart';
import '../../game/domain/player_color.dart';
import '../../game/presentation/shake_feedback_wrapper.dart';
import 'match_animation_lifecycle.dart';
import 'match_board_focus_frame.dart';
import 'match_destination_preview.dart';
import 'match_landing_celebration.dart';
import 'match_move_presentation_plan.dart';
import 'match_pawn_layer.dart';
import 'match_safe_star_layer.dart';

/// Board rendering and accepted-event effects share one authoritative transform.
/// Animation controllers remain owned and disposed by the match route.
class MatchBoardScene extends StatelessWidget {
  const MatchBoardScene({
    super.key,
    required this.game,
    required this.animations,
    required this.motion,
    required this.image,
    required this.onReadinessChanged,
    required this.canvasScale,
    required this.turnResolutionPending,
    required this.aiPlayers,
    required this.shakeKeys,
    required this.reduceMotion,
    required this.lastLandingPlan,
    required this.landingSequence,
    required this.selectedPawnIndex,
    required this.onMove,
    required this.onInvalidMove,
  });

  final LudoGame game;
  final MatchAnimationLifecycle animations;
  final Listenable motion;
  final ImageProvider image;
  final ValueChanged<bool> onReadinessChanged;
  final double canvasScale;
  final bool turnResolutionPending;
  final Set<PlayerColor> aiPlayers;
  final Map<String, GlobalKey<ShakeFeedbackWrapperState>> shakeKeys;
  final bool reduceMotion;
  final MatchMovePresentationPlan? lastLandingPlan;
  final int landingSequence;
  final int? selectedPawnIndex;
  final ValueChanged<int> onMove;
  final ValueChanged<int> onInvalidMove;

  double get _captureShake {
    if (reduceMotion || animations.captures.isEmpty) return 0;
    final t = (animations.elapsedMs - animations.approachMs) /
        MatchAnimationLifecycle.impactMs;
    return t <= 0 || t >= 1 ? 0 : math.sin(t * 4 * math.pi) * (1 - t) * 2;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
                      animation: motion,
                      builder: (_, __) => Transform.translate(
                        offset: Offset(_captureShake, 0),
                        child: CachedLudoBoard(
                          image: image,
                          onReadinessChanged: onReadinessChanged,
                          canvasScale: canvasScale,
                          overlays: [
                            const MatchBoardFocusFrame(),
                            const MatchSafeStarLayer(),
                            Positioned.fill(
                              child: MatchPawnLayer(
                                game: game,
                                animations: animations,
                                canvasScale: canvasScale,
                                isTurnResolutionPending:
                                    turnResolutionPending,
                                aiPlayers: aiPlayers,
                                shakeKeys: shakeKeys,
                                reduceMotion: reduceMotion,
                                lastLandingPlan: lastLandingPlan,
                                landingSequence: landingSequence,
                                onMove: onMove,
                                onInvalidMove: onInvalidMove,
                              ),
                            ),
                            if (landingSequence > 0 &&
                                lastLandingPlan != null)
                              MatchLandingCelebration(
                                key: ValueKey(landingSequence),
                                plan: lastLandingPlan!,
                              ),
                            if (lastLandingPlan?.feedback
                                case final String message)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Center(
                                    child: TweenAnimationBuilder<double>(
                                      key: ValueKey(
                                        'event-$landingSequence',
                                      ),
                                      tween: Tween(begin: 0, end: 1),
                                      duration: const Duration(
                                        milliseconds: 1500,
                                      ),
                                      builder: (context, progress, child) =>
                                          Opacity(
                                        opacity: 1 -
                                            ((progress - .8) * 5)
                                                .clamp(0.0, 1.0)
                                                .toDouble(),
                                        child: child,
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: const Color(0xDD211A0D),
                                          borderRadius:
                                              BorderRadius.circular(12),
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
                            if (selectedPawnIndex != null)
                              MatchDestinationPreview(
                                game: game,
                                selectedPawnIndex: selectedPawnIndex!,
                                animation: animations.preview,
                              ),
                          ],
                        ),
                      ),
                    );
  }
}
