import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/home/home_storage_controller.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final valid = SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
  final invalidSeat = valid.toJson()..['aiPlayers'] = ['unknown-seat'];
  final corruptValues = <String, Object>{
    'wrong preference type': true,
    'truncated JSON': '{not-json',
    'invalid AI seat': jsonEncode(invalidSeat),
  };
  for (final entry in corruptValues.entries) {
    for (final throws in [false, true]) {
      test(
          '${entry.key}: rejected cleanup ${throws ? 'throws' : 'returns false'} is recoverable',
          () async {
        SharedPreferences.resetStatic();
        const key = 'flutter.saved_local_match_v1';
        final durable = <String, Object>{
          key: entry.value,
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
          if (call.method == 'setString') {
            final args = call.arguments as Map;
            durable[args['key'] as String] = args['value'] as String;
            return true;
          }
          throw StateError('Unexpected operation: ${call.method}');
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(channel, null);
          SharedPreferences.resetStatic();
        });
        final home = HomeStorageController();
        addTearDown(home.dispose);
        await home.refreshNames();
        await home.refreshMatch();
        expect(home.matchProblem, HomeMatchStorageProblem.read);
        expect(home.ready, isFalse);
        expect(durable[key], entry.value);
        final preferences = await SharedPreferences.getInstance();
        expect(
          preferences.get('saved_local_match_v1'),
          entry.value,
          reason: 'Rejected native removal must not leave an empty stale cache',
        );

        accepts = true;
        await home.refreshMatch();
        expect(home.matchProblem, isNull);
        expect(home.ready, isTrue);
        expect(home.savedMatch, isNull);
        expect(durable.containsKey(key), isFalse);
        expect(
          durable['flutter.preferred_player_names_v1'],
          '{"orange":"Élan"}',
        );
        expect(durable['flutter.unrelated_setting'], isTrue);
        await const SavedMatchStore().save(valid);
        expect(
          (await const SavedMatchStore().load())!.encode(),
          valid.encode(),
        );
      });
    }
  }
}
