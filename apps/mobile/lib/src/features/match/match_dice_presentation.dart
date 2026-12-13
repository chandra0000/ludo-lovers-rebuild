import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../game/domain/player_color.dart';
import '../../game/presentation/luxury_dice.dart';

/// Reads presentation values and dispatches taps; never generates dice results.
class MatchDicePresentation extends StatelessWidget {
  const MatchDicePresentation({
    super.key,
    required this.player,
    required this.instruction,
    required this.reduceMotion,
    required this.targetValue,
    required this.rollId,
    required this.canRoll,
    required this.isWaitingForRoll,
    required this.onRollRequested,
    required this.onAnimationComplete,
  });

  final PlayerColor player;
  final String instruction;
  final bool reduceMotion;
  final int? targetValue;
  final int rollId;
  final bool canRoll;
  final bool isWaitingForRoll;
  final VoidCallback onRollRequested;
  final VoidCallback onAnimationComplete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
                      key: const Key('roll_dice'),
                      width: 88,
                      height: 96,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedAlign(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: switch (
                                player) {
                              PlayerColor.orange => Alignment.topLeft,
                              PlayerColor.green => Alignment.topRight,
                              PlayerColor.magenta => Alignment.bottomRight,
                              PlayerColor.blue => Alignment.bottomLeft,
                            },
                            child: ExcludeSemantics(
                              child: Icon(
                                switch (player) {
                                  PlayerColor.orange => Icons.north_west,
                                  PlayerColor.green => Icons.north_east,
                                  PlayerColor.magenta => Icons.south_east,
                                  PlayerColor.blue => Icons.south_west,
                                },
                                size: 16,
                                color: const Color(0xFFFFD36B),
                              ),
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                            key:
                                ValueKey(instruction == 'No legal move'),
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 550),
                            builder: (context, t, child) => Transform.translate(
                              offset: Offset(
                                !reduceMotion &&
                                        instruction == 'No legal move'
                                    ? 3 * math.sin(t * math.pi * 6) * (1 - t)
                                    : 0,
                                0,
                              ),
                              child: child,
                            ),
                            child: LuxuryDiceButton(
                              key: const Key('animated_dice'),
                              size: 64,
                              visualScale: .88,
                              targetValue: targetValue,
                              rollId: rollId,
                              canRoll: canRoll,
                              isWaitingForRoll: isWaitingForRoll,
                              onRollRequested: onRollRequested,
                              onAnimationComplete: onAnimationComplete,
                            ),
                          ),
                        ],
                      ),
                    );
  }
}
