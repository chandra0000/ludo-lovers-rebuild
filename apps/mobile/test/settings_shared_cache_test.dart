import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/feedback_preferences_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('feedback reload cannot replace an acknowledged match with stale cache',
      () async {
    SharedPreferences.resetStatic();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      SharedPreferences.resetStatic();
    });
    final initial =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
    final next = SavedMatch(
      game: initial.game.roll(1, commandId: 'accepted-roll'),
      aiPlayers: {},
      aiSeed: 17,
    );
    final durable = <String, Object>{
      'flutter.saved_local_match_v1': initial.encode(),
    };
    final started = Completer<void>();
    final release = Completer<void>();
    var writing = false;
    var concurrentReloads = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAll') {
        if (writing) concurrentReloads++;
        return Map<String, Object>.from(durable);
      }
      final args = call.arguments as Map;
      if (call.method == 'setString') {
        writing = true;
        started.complete();
        await release.future;
        durable[args['key'] as String] = args['value'] as String;
        writing = false;
        return true;
      }
      throw StateError('Unexpected ${call.method}');
    });
    final saving = const SavedMatchStore().save(next);
    await started.future;
    final loadingFeedback = const FeedbackPreferencesStore().load();
    await Future<void>.delayed(Duration.zero);
    release.complete();
    await Future.wait<Object?>([saving, loadingFeedback]);
    final restored = await const SavedMatchStore().load();
    expect(restored!.game.encodeSnapshot(), next.game.encodeSnapshot());
    expect(concurrentReloads, 0);
  });
}
