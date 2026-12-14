import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/features/match/match_animation_lifecycle.dart';
import 'package:ludo_lovers/src/features/match/match_board_artwork.dart';
import 'package:ludo_lovers/src/features/match/match_board_scene.dart';
import 'package:ludo_lovers/src/features/match/match_landing_celebration.dart';
import 'package:ludo_lovers/src/features/match/match_move_presentation_plan.dart';
import 'package:ludo_lovers/src/features/match/match_pawn_layer.dart';
import 'package:ludo_lovers/src/features/match/match_status_presentation.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/match_player_profile.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';

import 'support/wait_for_board_artwork.dart';

void main() {
  testWidgets(
      'animation ticks read fresh capture and landing data without rebuilding the owner',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(576, 1024);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final animation = ValueNotifier<int>(0);
    final animations = MatchAnimationLifecycle(
      vsync: tester,
      onMovementTick: () {},
      onMovementStatus: (_) {},
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      animations.dispose();
      animation.dispose();
    });
    final game = LudoGame.fromProgress(
      activePlayer: PlayerColor.orange,
      pawnProgress: {
        PlayerColor.orange: [0, -1, -1, -1],
      },
    );
    final moved = game.roll(1).movePawn(0);
    final plan = MatchMovePresentationPlan.fromEvents(
      events: moved.events,
      player: PlayerColor.orange,
      pawnIndex: 0,
    );
    MatchBoardFrame frame = MatchBoardFrame(
      game: game,
      captureShake: 0,
      isTurnResolutionPending: false,
      reduceMotion: true,
      lastLandingPlan: null,
      landingSequence: 0,
      selectedPawnIndex: null,
    );
    var ownerBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Builder(
              builder: (_) {
                ownerBuilds++;
                return MatchBoardScene(
                  image: const AssetImage(MatchBoardArtwork.assetPath),
                  canvasScale: 1,
                  animation: animation,
                  animations: animations,
                  readFrame: () => frame,
                  aiPlayers: const {},
                  shakeKeys: {},
                  onReadinessChanged: (_) {},
                  onMove: (_) {},
                  onInvalidMove: (_) {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await waitForBoardArtwork(tester);
    final beforeBuilds = ownerBuilds;
    expect(find.byType(MatchLandingCelebration), findsNothing);
    frame = MatchBoardFrame(
      game: moved,
      captureShake: 3,
      isTurnResolutionPending: false,
      reduceMotion: true,
      lastLandingPlan: plan,
      landingSequence: 1,
      selectedPawnIndex: null,
    );
    animation.value++;
    await tester.pump();
    expect(ownerBuilds, beforeBuilds);
    expect(find.byType(MatchLandingCelebration), findsOneWidget);
    final pawns = tester.widget<MatchPawnLayer>(find.byType(MatchPawnLayer));
    expect(pawns.game, same(moved));
    expect(pawns.lastLandingPlan, same(plan));
    expect(pawns.landingSequence, 1);
    expect(
      find.descendant(
        of: find.byType(MatchBoardScene),
        matching: find.byWidgetPredicate(
          (w) => w is Transform && w.transform.storage[12] == 3,
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('status projection preserves role names instructions and accepted state',
      () {
    final initial = LudoGame.initial();
    final profiles =
        MatchPlayerProfile.local(names: {PlayerColor.orange: 'Élan'});
    MatchStatusPresentation status({
      LudoGame? game,
      bool ready = true,
      bool moving = false,
      bool rolling = false,
      bool pending = false,
      Set<PlayerColor> bots = const {},
    }) =>
        MatchStatusPresentation(
          game: game ?? initial,
          profiles: profiles,
          presentedPlayer: PlayerColor.orange,
          aiPlayers: bots,
          sceneReady: ready,
          movementBusy: moving,
          diceBusy: rolling,
          resolutionPending: pending,
          movingPlayer: PlayerColor.blue,
        );
    expect(status(ready: false).semanticLabel, 'Preparing the board');
    expect(status().visibleText, 'Roll dice · Élan');
    expect(status().semanticLabel, 'ORANGE · YOUR TURN. Roll dice');
    expect(status(bots: {PlayerColor.orange}).actionInstruction, 'AI thinking');
    expect(status(rolling: true).actionInstruction, 'Rolling dice');
    expect(status(moving: true).visibleText, 'Pawn moving · BLUE');
    final pending = initial.roll(1);
    final before = pending.encodeSnapshot();
    expect(status(game: pending, pending: true).actionInstruction, 'No moves');
    expect(
      status(game: initial.roll(6), pending: true).actionInstruction,
      'Pawn moving',
    );
    expect(status(game: initial.roll(6)).actionInstruction, 'Choose a pawn');
    expect(pending.encodeSnapshot(), before);
  });
}
