import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../game/domain/player_color.dart';
import '../../game/presentation/luxury_dice.dart';

/// Read-only dice dock; callbacks submit intentions to the owning match screen.
class MatchDicePresentation extends StatelessWidget {
  const MatchDicePresentation({
    super.key,
    required this.directionPlayer,
    required this.reduceMotion,
    required this.actionInstruction,
    required this.targetValue,
    required this.rollId,
    required this.canRoll,
    required this.isWaitingForRoll,
    required this.onRollRequested,
    required this.onAnimationComplete,
  });
  final PlayerColor directionPlayer;
  final bool reduceMotion;
  final String actionInstruction;
  final int? targetValue;
  final int rollId;
  final bool canRoll;
  final bool isWaitingForRoll;
  final VoidCallback onRollRequested;
  final VoidCallback onAnimationComplete;
  @override
  Widget build(BuildContext context) => SizedBox(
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
              alignment: switch (directionPlayer) {
                PlayerColor.orange => Alignment.topLeft,
                PlayerColor.green => Alignment.topRight,
                PlayerColor.magenta => Alignment.bottomRight,
                PlayerColor.blue => Alignment.bottomLeft,
              },
              child: ExcludeSemantics(
                child: Icon(
                  switch (directionPlayer) {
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
              key: ValueKey(actionInstruction == 'No legal move'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 550),
              builder: (context, t, child) => Transform.translate(
                offset: Offset(
                  !reduceMotion && actionInstruction == 'No legal move'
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
