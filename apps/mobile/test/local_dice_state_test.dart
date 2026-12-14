import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/game/application/local_dice_sequence.dart';
import 'package:ludo_lovers/src/game/domain/persistence/local_dice_state.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';

void main() {
  for (final seed in [
    0,
    1,
    17,
    -1,
    20261110,
    0x80000000,
    0x7fffffffffffffff,
    -0x8000000000000000,
  ]) {
    test(
        'versioned state matches 4096 pinned native VM dice draws for seed $seed',
        () {
      final reference = math.Random(seed);
      var state = LocalDiceState.seeded(seed);
      for (var i = 0; i < 4096; i++) {
        final next = state.next();
        expect(next.$2, reference.nextInt(6) + 1, reason: 'draw $i');
        state = LocalDiceState.fromJson(next.$1.toJson());
      }
    });
  }
  test('peek retries and rejected attempts do not advance saved state', () {
    final sequence = LocalDiceSequence(LocalDiceState.seeded(17));
    final before = sequence.state.toJson();
    final first = sequence.peek;
    expect(sequence.peek, first);
    expect(sequence.state.toJson(), before);
    final restored =
        LocalDiceSequence(LocalDiceState.fromJson(sequence.state.toJson()));
    expect(restored.peek, first);
    sequence.commit();
    restored.commit();
    expect(sequence.state.toJson(), restored.state.toJson());
    expect(() => sequence.commit(), throwsStateError);
  });
  test('v1-v4 migration retains legacy seed reset, then v5 continues', () {
    final original =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
    for (final version in [1, 2, 3, 4]) {
      final json = original.toJson()
        ..['schemaVersion'] = version
        ..remove('humanDiceState');
      final migrated = SavedMatch.fromJson(json);
      expect(migrated.game.encodeSnapshot(), original.game.encodeSnapshot());
      expect(
        migrated.humanDiceState.toJson(),
        LocalDiceState.seeded(17).toJson(),
      );
      expect(migrated.toJson()['schemaVersion'], 5);
    }
    final sequence = LocalDiceSequence(original.humanDiceState);
    expect(sequence.peek, inInclusiveRange(1, 6));
    sequence.commit();
    final saved = SavedMatch(
      game: original.game,
      aiPlayers: {},
      aiSeed: 17,
      humanDiceState: sequence.state,
    );
    expect(
      SavedMatch.decode(saved.encode()).humanDiceState.toJson(),
      sequence.state.toJson(),
    );
  });
  test('malformed or unknown v5 dice state fails closed', () {
    final valid =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
    for (final state in [
      null,
      {
        'algorithm': LocalDiceState.algorithm,
        'low': 0xffffffff,
        'high': 0xffffda60,
      },
      {'algorithm': LocalDiceState.algorithm, 'low': 1, 'high': 0xffffffff},
      {'algorithm': 'unknown', 'low': 1, 'high': 1},
      {'algorithm': LocalDiceState.algorithm, 'low': 0, 'high': 0},
      {'algorithm': LocalDiceState.algorithm, 'low': -1, 'high': 1},
      {'algorithm': LocalDiceState.algorithm, 'low': 1, 'high': 0x100000000},
    ]) {
      final json = valid.toJson()..['humanDiceState'] = state;
      expect(() => SavedMatch.fromJson(json), throwsFormatException);
    }
    final future = valid.toJson()..['schemaVersion'] = 6;
    expect(() => SavedMatch.fromJson(future), throwsFormatException);
  });
}
