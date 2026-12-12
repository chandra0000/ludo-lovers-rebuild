import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final throws in [false, true]) {
    test(
        'rejected removal ${throws ? 'exception' : 'false'} never claims durable success',
        () async {
      SharedPreferences.resetStatic();
      final saved =
          SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
      final durable = <String, Object>{
        'flutter.saved_local_match_v1': saved.encode(),
        'flutter.preferred_player_names_v1': '{"orange":"Élan"}',
        'flutter.unrelated_setting': true,
      };
      var accepts = false;
      const channel = MethodChannel('plugins.flutter.io/shared_preferences');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getAll') return Map<String, Object>.from(durable);
        if (call.method == 'remove') {
          if (!accepts) {
            if (throws) throw PlatformException(code: 'storage_unavailable');
            return false;
          }
          durable.remove((call.arguments as Map)['key']);
          return true;
        }
        throw StateError('Unexpected storage operation');
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        SharedPreferences.resetStatic();
      });
      const store = SavedMatchStore();
      expect((await store.load())!.aiSeed, 17);
      await expectLater(
        store.clear(),
        throws ? throwsA(isA<PlatformException>()) : throwsStateError,
      );
      expect((await store.load())!.encode(), saved.encode());
      expect(durable['flutter.saved_local_match_v1'], saved.encode());
      accepts = true;
      await store.clear();
      expect(await store.load(), isNull);
      expect(durable.containsKey('flutter.saved_local_match_v1'), isFalse);
      expect(durable['flutter.preferred_player_names_v1'], '{"orange":"Élan"}');
      expect(durable['flutter.unrelated_setting'], isTrue);
    });
  }
}
