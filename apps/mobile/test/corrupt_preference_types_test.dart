import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/player_name_preferences.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'startup reaches Home with corrupted save and name preference types',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'saved_local_match_v1': 42,
      PlayerNamePreferences.storageKey: <String>['invalid'],
      'unrelated_preference': 'keep',
    });
    await tester.pumpWidget(const LudoLoversApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open_game_setup')), findsOneWidget);
    expect(find.byKey(const Key('resume_saved_match')), findsNothing);
    expect(tester.takeException(), isNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('saved_local_match_v1'), isFalse);
    expect(
      preferences.containsKey(PlayerNamePreferences.storageKey),
      isFalse,
    );
    expect(preferences.getString('unrelated_preference'), 'keep');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  for (final invalid in <Object>[
    true,
    42,
    1.5,
    <String>['invalid'],
  ]) {
    test(
        'wrong-type save ${invalid.runtimeType} is rejected without losing names',
        () async {
      SharedPreferences.setMockInitialValues({
        'saved_local_match_v1': invalid,
        PlayerNamePreferences.storageKey: '{"orange":"Zoë"}',
        'unrelated_preference': 'keep',
      });
      expect(await const SavedMatchStore().load(), isNull);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.containsKey('saved_local_match_v1'), isFalse);
      expect(
        await const PlayerNamePreferences().load(),
        {PlayerColor.orange: 'Zoë'},
      );
      expect(preferences.getString('unrelated_preference'), 'keep');
    });
    test('wrong-type names ${invalid.runtimeType} do not discard a saved match',
        () async {
      final saved =
          SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
      SharedPreferences.setMockInitialValues({
        'saved_local_match_v1': saved.encode(),
        PlayerNamePreferences.storageKey: invalid,
        'unrelated_preference': 'keep',
      });
      expect(await const PlayerNamePreferences().load(), isEmpty);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.containsKey(PlayerNamePreferences.storageKey),
        isFalse,
      );
      expect(
        (await const SavedMatchStore().load())!.game.encodeSnapshot(),
        saved.game.encodeSnapshot(),
      );
      expect(preferences.getString('unrelated_preference'), 'keep');
    });
  }
}
