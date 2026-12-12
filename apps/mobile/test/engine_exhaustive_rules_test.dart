import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/game/domain/board_geometry.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/match_configuration.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';
import 'package:ludo_lovers/src/game/domain/team_up_policy.dart';

const profiles = [
  LudoRuleProfile.currentV1,
  LudoRuleProfile.currentV2,
  LudoRuleProfile.classicV1,
  LudoRuleProfile.quickV1,
  LudoRuleProfile.teamUpV1,
];
List<int> yardWith(int progress) => [progress, -1, -1, -1];
int relative(PlayerColor color, int cell) =>
    (cell - color.entryIndex + 52) % 52;
List<int> positions(LudoGame game, PlayerColor color) =>
    game.players.singleWhere((p) => p.color == color).pawnProgress;

void main() {
  test('approved default is current@1, independent from optional mode profiles',
      () {
    const approved = LudoRuleProfile(id: 'ludo-lovers-current', version: 1);
    expect(LudoGame.initial().ruleProfile, approved);
    for (final count in [2, 3, 4]) {
      expect(
        ModeRegistry.create(MatchMode.compatibility, playerCount: count)
            .ruleProfile,
        approved,
      );
    }
    expect(approved.extraTurnOnFinish, isFalse);
    expect(approved.threeConsecutiveSixesPenalty, isFalse);
    expect(approved.captureOnlySingleOpponentPawn, isFalse);
    expect(approved.enableHardBlockade, isFalse);
  });

  for (final color in PlayerColor.turnOrder) {
    test('${color.name}: complete wraparound, private lane and yard anchors',
        () {
      final route = [
        for (var p = 0; p < 51; p++) BoardGeometry.physicalTrackCell(color, p),
      ];
      expect(route.toSet(), {
        for (var c = 0; c < 52; c++)
          if (c != (color.entryIndex + 51) % 52) c,
      });
      expect(
        () => BoardGeometry.physicalTrackCell(color, 51),
        throwsRangeError,
      );
      for (var p = 0; p < 51; p++) {
        expect(route[p], (color.entryIndex + p) % 52);
      }
      for (var p = 0; p <= 56; p++) {
        final actual = BoardGeometry.normalizedPosition(color, p, 0);
        final expected = p < 51
            ? BoardGeometry.trackPosition((color.entryIndex + p) % 52)
            : p < 56
                ? BoardGeometry.homeLanePosition(color, p - 51)
                : BoardGeometry.finishPosition;
        expect(actual, expected, reason: '${color.name}/$p');
      }
      final yard = {
        for (var pawn = 0; pawn < 4; pawn++)
          BoardGeometry.normalizedPosition(color, -1, pawn),
      };
      expect(yard, hasLength(4));
      expect(BoardGeometry.seats[color]!.homeLane.toSet(), hasLength(5));
    });
    for (final profile in profiles) {
      test(
          '${color.name}/${profile.id}@${profile.version}: third-six isolation',
          () {
        var game = LudoGame.fromProgress(
          activePlayer: color,
          ruleProfile: profile,
          pawnProgress: {},
        );
        game = game.roll(6).movePawn(0).roll(6).movePawn(0);
        final snapshot = game.encodeSnapshot();
        final third = game.roll(6);
        expect(third.events.whereType<DiceRolled>().single.value, 6);
        expect(
          third.events.whereType<ConsecutiveSixPenalty>().length,
          profile.threeConsecutiveSixesPenalty ? 1 : 0,
        );
        expect(
          third.activePlayer,
          profile.threeConsecutiveSixesPenalty ? color.next : color,
        );
        expect(
          third.diceValue,
          profile.threeConsecutiveSixesPenalty ? null : 6,
        );
        expect(third.stateVersion, 5);
        expect(game.encodeSnapshot(), snapshot);
        expect(
          LudoGame.decodeSnapshot(third.encodeSnapshot()).encodeSnapshot(),
          third.encodeSnapshot(),
        );
      });
      test(
          '${color.name}/${profile.id}@${profile.version}: every progress and die',
          () {
        for (var from = -1; from <= 56; from++) {
          for (var die = 1; die <= 6; die++) {
            final game = LudoGame.fromProgress(
              activePlayer: color,
              ruleProfile: profile,
              pawnProgress: {color: yardWith(from)},
            );
            final before = game.encodeSnapshot();
            final rolled = game.roll(die);
            final evaluation = rolled.evaluatePawnMove(0);
            final legal = from == -1 ? die == 6 : from < 56 && from + die <= 56;
            final label = '${color.name}/${profile.id}/$from/$die';
            expect(evaluation is ValidMove, legal, reason: label);
            if (legal) {
              final target = from == -1 ? 0 : from + die;
              expect(
                (evaluation as ValidMove).pathTiles,
                [for (var p = from + 1; p <= target; p++) p],
                reason: label,
              );
              final moved = rolled.movePawn(0);
              expect(positions(moved, color).first, target, reason: label);
              expect(moved.events.whereType<PawnMoved>().single.to, target);
              final bonus =
                  die == 6 || target == 56 && profile.extraTurnOnFinish;
              expect(
                moved.events.whereType<ExtraTurnGranted>().length,
                bonus ? 1 : 0,
              );
              expect(moved.activePlayer, bonus ? color : color.next);
              expect(moved.stateVersion, 2);
            } else {
              expect(() => rolled.movePawn(0), throwsStateError);
            }
            expect(
              game.encodeSnapshot(),
              before,
              reason: 'Input mutated: $label',
            );
          }
        }
      });
    }
    for (final profile in [
      LudoRuleProfile.currentV1,
      LudoRuleProfile.classicV1,
    ]) {
      test(
          '${color.name}/${profile.id}: every reachable capture cell and stack size',
          () {
        for (final opponent in PlayerColor.turnOrder.where((c) => c != color)) {
          for (var target = 1; target < 51; target++) {
            final cell = (color.entryIndex + target) % 52;
            final victim = relative(opponent, cell);
            if (victim >= 51) continue;
            for (var count = 1; count <= 4; count++) {
              final rolled = LudoGame.fromProgress(
                activePlayer: color,
                ruleProfile: profile,
                pawnProgress: {
                  color: yardWith(target - 1),
                  opponent: [
                    for (var i = 0; i < 4; i++) i < count ? victim : -1,
                  ],
                },
              ).roll(1);
              final safe = BoardGeometry.safeTrackCells.contains(cell);
              // Existing Classic protects stacks even on safe destinations.
              // This freezes current semantics; changing that needs a new profile decision.
              if (profile.captureOnlySingleOpponentPawn && count > 1) {
                expect(
                  (rolled.evaluatePawnMove(0) as InvalidMove).reason,
                  MoveInvalidReason.landingOnProtectedStack,
                );
                expect(() => rolled.movePawn(0), throwsStateError);
                continue;
              }
              final moved = rolled.movePawn(0);
              expect(
                moved.events.whereType<PawnCaptured>().length,
                safe ? 0 : count,
              );
              expect(positions(moved, opponent), [
                for (var i = 0; i < 4; i++) i < count && safe ? victim : -1,
              ]);
              expect(moved.activePlayer, safe ? color.next : color);
              expect(
                moved.events.whereType<ExtraTurnGranted>().length,
                safe ? 0 : 1,
              );
            }
          }
        }
      });
    }
    test('${color.name}: friendly sharing and all eight safe cells in Team Up',
        () {
      final partner = TeamUpPolicy.teammate(color);
      for (var target = 1; target < 51; target++) {
        final cell = (color.entryIndex + target) % 52;
        final friend = relative(partner, cell);
        if (friend >= 51) continue;
        final moved = LudoGame.fromProgress(
          activePlayer: color,
          ruleProfile: LudoRuleProfile.teamUpV1,
          pawnProgress: {
            color: yardWith(target - 1),
            partner: yardWith(friend),
          },
        ).roll(1).movePawn(0);
        expect(positions(moved, partner).first, friend);
        expect(moved.events.whereType<TeamPawnCaptured>(), isEmpty);
      }
      for (final cell in BoardGeometry.safeTrackCells) {
        final target = relative(color, cell);
        final opponent = color.next;
        final other = TeamUpPolicy.teammate(opponent);
        final g = LudoGame.fromProgress(
          activePlayer: color,
          ruleProfile: LudoRuleProfile.teamUpV1,
          pawnProgress: {
            color: yardWith(target == 0 ? -1 : target - 1),
            opponent: List.filled(4, relative(opponent, cell)),
            other: List.filled(4, relative(other, cell)),
          },
        ).roll(target == 0 ? 6 : 1).movePawn(0);
        expect(
          positions(g, opponent),
          List.filled(4, relative(opponent, cell)),
        );
        expect(positions(g, other), List.filled(4, relative(other, cell)));
        expect(g.events.whereType<TeamPawnCaptured>(), isEmpty);
        expect(g.teamCapturePriority, isEmpty);
      }
    });
    test(
        '${color.name}: Team Up arrival size matrix from one to eight per team',
        () {
      final partner = TeamUpPolicy.teammate(color);
      final enemy = color.next;
      final enemyPartner = TeamUpPolicy.teammate(enemy);
      final cell = (color.entryIndex + 5) % 52;
      for (var friendly = 1; friendly <= 8; friendly++) {
        for (var opposing = 1; opposing <= 8; opposing++) {
          final ownOnTile = (friendly - 1).clamp(0, 3);
          final g = LudoGame.fromProgress(
            activePlayer: color,
            ruleProfile: LudoRuleProfile.teamUpV1,
            pawnProgress: {
              color: [4, for (var i = 0; i < 3; i++) i < ownOnTile ? 5 : -1],
              partner: [
                for (var i = 0; i < 4; i++)
                  i < friendly - 1 - ownOnTile ? relative(partner, cell) : -1,
              ],
              enemy: [
                for (var i = 0; i < 4; i++)
                  i < opposing ? relative(enemy, cell) : -1,
              ],
              enemyPartner: [
                for (var i = 0; i < 4; i++)
                  i < opposing - 4 ? relative(enemyPartner, cell) : -1,
              ],
            },
            teamCapturePriority: {
              if (friendly > 1) cell: TeamUpPolicy.teamFor(enemy),
            },
          ).roll(1).movePawn(0);
          final captures = g.events.whereType<TeamPawnCaptured>().toList();
          expect(captures.length, friendly == opposing ? opposing : 0);
          expect(
            captures.every(
              (c) =>
                  c.byTeam == TeamUpPolicy.teamFor(color) &&
                  c.cause == TeamCaptureCause.arrival,
            ),
            isTrue,
          );
          expect(
            g.teamCapturePriority,
            friendly == opposing
                ? <int, TeamUpTeam>{}
                : {cell: TeamUpPolicy.teamFor(color)},
          );
          expect(
            g.events.whereType<ExtraTurnGranted>().length,
            friendly == opposing ? 1 : 0,
          );
          expect(
            LudoGame.decodeSnapshot(g.encodeSnapshot()).encodeSnapshot(),
            g.encodeSnapshot(),
          );
        }
      }
    });
    test('${color.name}: departure priority and protected stacks, all sizes',
        () {
      final partner = TeamUpPolicy.teammate(color);
      final enemy = color.next;
      final enemyPartner = TeamUpPolicy.teammate(enemy);
      final cell = (color.entryIndex + 5) % 52;
      for (var friendly = 1; friendly <= 8; friendly++) {
        for (var opposing = 1; opposing <= 8; opposing++) {
          for (final ownsPriority in [false, true]) {
            final ownOnTile = (friendly - 1).clamp(0, 3);
            final priority = ownsPriority
                ? TeamUpPolicy.teamFor(color)
                : TeamUpPolicy.teamFor(enemy);
            final g = LudoGame.fromProgress(
              activePlayer: color,
              ruleProfile: LudoRuleProfile.teamUpV1,
              pawnProgress: {
                color: [
                  5,
                  for (var i = 0; i < 3; i++) i < ownOnTile ? 5 : -1,
                ],
                partner: [
                  for (var i = 0; i < 4; i++)
                    i < friendly - 1 - ownOnTile ? relative(partner, cell) : -1,
                ],
                enemy: [
                  for (var i = 0; i < 4; i++)
                    i < opposing ? relative(enemy, cell) : -1,
                ],
                enemyPartner: [
                  for (var i = 0; i < 4; i++)
                    i < opposing - 4 ? relative(enemyPartner, cell) : -1,
                ],
              },
              teamCapturePriority: {
                cell: priority,
              },
            ).roll(1).movePawn(0);
            final captures = g.events.whereType<TeamPawnCaptured>().toList();
            expect(captures.length, ownsPriority ? 0 : friendly - 1);
            expect(
              captures.every(
                (c) =>
                    c.byTeam == TeamUpPolicy.teamFor(enemy) &&
                    c.cause == TeamCaptureCause.protectedDeparture &&
                    TeamUpPolicy.teamFor(c.victim) ==
                        TeamUpPolicy.teamFor(color),
              ),
              isTrue,
            );
            expect(
              g.teamCapturePriority,
              ownsPriority && friendly > 1
                  ? {cell: priority}
                  : <int, TeamUpTeam>{},
            );
            expect(g.events.whereType<ExtraTurnGranted>(), isEmpty);
            expect(g.activePlayer, color.next);
            expect(
              LudoGame.decodeSnapshot(g.encodeSnapshot()).encodeSnapshot(),
              g.encodeSnapshot(),
            );
          }
        }
      }
    });
    test(
        '${color.name}: all four finishing pawns require the partner to finish',
        () {
      final partner = TeamUpPolicy.teammate(color);
      for (var pawn = 0; pawn < 4; pawn++) {
        for (final partnerFinished in [false, true]) {
          final g = LudoGame.fromProgress(
            activePlayer: color,
            ruleProfile: LudoRuleProfile.teamUpV1,
            pawnProgress: {
              color: [for (var i = 0; i < 4; i++) i == pawn ? 55 : 56],
              partner: [56, 56, 56, partnerFinished ? 56 : 54],
            },
          ).roll(1).movePawn(pawn);
          expect(g.winner, partnerFinished ? color : null);
          expect(
            g.winningTeam,
            partnerFinished ? TeamUpPolicy.teamFor(color) : null,
          );
          expect(g.events.whereType<TeamWon>().length, partnerFinished ? 1 : 0);
          expect(
            g.events.whereType<GameCompleted>().length,
            partnerFinished ? 1 : 0,
          );
          if (!partnerFinished) {
            expect(g.activePlayer, partner);
            expect(
              g.events.whereType<TeamTurnTransferred>().single.bonus,
              isTrue,
            );
          }
        }
      }
    });
  }
  test('all sixteen finished-seat subsets preserve team recipients and victory',
      () {
    for (var mask = 0; mask < 16; mask++) {
      final finished = {
        for (var i = 0; i < 4; i++)
          if (mask & (1 << i) != 0) PlayerColor.turnOrder[i],
      };
      for (final seat in PlayerColor.turnOrder) {
        final partner = TeamUpPolicy.teammate(seat);
        expect(
          TeamUpPolicy.recipient(seat, finished),
          !finished.contains(seat)
              ? seat
              : !finished.contains(partner)
                  ? partner
                  : null,
        );
        expect(
          TeamUpPolicy.hasWon(TeamUpPolicy.teamFor(seat), finished),
          finished.contains(seat) && finished.contains(partner),
        );
        if (finished.length < 4) {
          var expected = seat.next;
          while (finished.contains(expected) &&
              finished.contains(TeamUpPolicy.teammate(expected))) {
            expected = expected.next;
          }
          final next = TeamUpPolicy.nextTurn(seat, finished);
          expect(next.scheduled, expected);
          expect(finished.contains(next.active), isFalse);
        } else {
          expect(() => TeamUpPolicy.nextTurn(seat, finished), throwsStateError);
        }
      }
    }
  });
}
