import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/match/match_persistence_controller.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

SavedMatch _saved(int seed) => SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: seed);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const key = 'flutter.saved_local_match_v1';
  setUp(SharedPreferences.resetStatic);
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    SharedPreferences.resetStatic();
  });

  test('pending saves from older screens cannot overwrite a newer match', () async {
    final firstStarted = Completer<void>();
    final release = Completer<void>();
    final durable = <String, Object>{};
    final started = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAll') return Map<String, Object>.from(durable);
      if (call.method == 'setString') {
        final args = call.arguments as Map;
        final encoded = args['value'] as String;
        final seed = SavedMatch.decode(encoded).aiSeed;
        started.add(seed);
        if (seed == 1) { firstStarted.complete(); await release.future; }
        durable[args['key'] as String] = encoded;
        return true;
      }
      throw StateError('Unexpected ${call.method}');
    });
    final old = MatchPersistenceController();
    final newer = MatchPersistenceController();
    final first = old.persist(_saved(1));
    final second = old.persist(_saved(2));
    final third = newer.persist(_saved(3));
    await firstStarted.future;
    await Future<void>.delayed(Duration.zero);
    final beforeRelease = List<int>.of(started);
    release.complete();
    await Future.wait([first, second, third]);
    expect(beforeRelease, [1]);
    expect(started, [1, 2, 3]);
    expect(SavedMatch.decode(durable[key] as String).aiSeed, 3);
  });

  test('clear waits for older pending writes so a removed save cannot return', () async {
    final firstStarted = Completer<void>();
    final release = Completer<void>();
    final durable = <String, Object>{};
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAll') return Map<String, Object>.from(durable);
      final args = call.arguments as Map;
      if (call.method == 'setString') {
        firstStarted.complete(); await release.future;
        durable[args['key'] as String] = args['value'] as String;
        return true;
      }
      if (call.method == 'remove') { durable.remove(args['key']); return true; }
      throw StateError('Unexpected ${call.method}');
    });
    const store = SavedMatchStore();
    final writing = store.save(_saved(1));
    await firstStarted.future;
    final clearing = store.clear();
    await Future<void>.delayed(Duration.zero);
    release.complete();
    await Future.wait([writing, clearing]);
    expect(await store.load(refresh: true), isNull);
  });

  for (final thrown in [false, true]) {
    test('failed native write ${thrown ? 'throws' : 'returns false'} cannot leak an unacknowledged cached save', () async {
      final durable = <String, Object>{key: _saved(1).encode()};
      var accepts = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getAll') return Map<String, Object>.from(durable);
        if (call.method == 'setString') {
          if (!accepts) {
            if (thrown) throw PlatformException(code: 'write_failed');
            return false;
          }
          final args = call.arguments as Map;
          durable[args['key'] as String] = args['value'] as String;
          return true;
        }
        throw StateError('Unexpected ${call.method}');
      });
      const store = SavedMatchStore();
      await expectLater(store.save(_saved(2)), thrown ? throwsA(isA<PlatformException>()) : throwsStateError);
      expect((await store.load())!.aiSeed, 1);
      accepts = true;
      await store.save(_saved(3));
      expect((await store.load())!.aiSeed, 3);
    });
  }
}
