import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/game/domain/feedback_preferences.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/feedback_preferences_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const nativeKey = 'flutter.game_feedback_preferences_v1';
  setUp(SharedPreferences.resetStatic);
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    SharedPreferences.resetStatic();
  });
  for (final cleanup in [false, true]) {
    for (final throwing in [false, true]) {
      test(
          'rejected ${cleanup ? 'cleanup' : 'save'} ${throwing ? 'throw' : 'false'} retains durable preference and permits retry',
          () async {
        final previous = jsonEncode(const FeedbackPreferences().toJson());
        final durable = <String, Object>{
          nativeKey: cleanup ? '{broken' : previous,
          'flutter.saved_local_match_v1': 'preserve match',
        };
        var accepts = false;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getAll') return Map<String, Object>.from(durable);
          final args = call.arguments as Map;
          if (!accepts) {
            if (throwing) throw PlatformException(code: 'disk_unavailable');
            return false;
          }
          if (call.method == 'remove') durable.remove(args['key']);
          if (call.method == 'setString') {
            durable[args['key'] as String] = args['value'] as String;
          }
          return true;
        });
        const store = FeedbackPreferencesStore();
        final failed = cleanup
            ? store.load()
            : store.save(const FeedbackPreferences(reduceMotion: true));
        await expectLater(
          failed,
          throwing ? throwsA(isA<PlatformException>()) : throwsStateError,
        );
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.get(FeedbackPreferencesStore.storageKey),
          durable[nativeKey],
        );
        accepts = true;
        if (cleanup) await store.load();
        await store.save(const FeedbackPreferences(reduceMotion: true));
        expect((await store.load()).reduceMotion, isTrue);
        expect(durable['flutter.saved_local_match_v1'], 'preserve match');
      });
    }
  }
  test('slow older feedback save cannot overwrite newer screen preference',
      () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final durable = <String, Object>{};
    var writes = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAll') return Map<String, Object>.from(durable);
      final args = call.arguments as Map;
      if (++writes == 1) {
        started.complete();
        await release.future;
      }
      durable[args['key'] as String] = args['value'] as String;
      return true;
    });
    const store = FeedbackPreferencesStore();
    final first = store.save(const FeedbackPreferences(sound: true));
    await started.future;
    final last = store.save(const FeedbackPreferences(reduceMotion: true));
    await Future<void>.delayed(Duration.zero);
    release.complete();
    await Future.wait([first, last]);
    SharedPreferences.resetStatic();
    final restored = await store.load();
    expect(restored.reduceMotion, isTrue);
    expect(restored.sound, isFalse);
  });
}
