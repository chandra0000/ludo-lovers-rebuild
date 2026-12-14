import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';

class _Routes extends NavigatorObserver {
  var pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
    super.didPush(route, previousRoute);
  }
}

void main() {
  for (final actions in const [
    ['open_game_setup', 'open_game_setup'],
    ['open_mode_selection', 'open_mode_selection'],
    ['open_play_guide', 'open_play_guide'],
    ['open_game_setup', 'open_onboarding_guide'],
    ['open_onboarding_guide', 'open_mode_selection'],
    ['discard_saved_match', 'discard_saved_match'],
    ['discard_saved_match', 'open_mode_selection'],
  ]) {
    testWidgets('one lobby route for competing actions $actions',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'saved_local_match_v1': SavedMatch(
          game: LudoGame.initial(),
          aiPlayers: {},
          aiSeed: 17,
        ).encode(),
      });
      final routes = _Routes();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [routes],
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final first = tester
          .widget<ButtonStyleButton>(find.byKey(Key(actions[0])))
          .onPressed!;
      final second = tester
          .widget<ButtonStyleButton>(find.byKey(Key(actions[1])))
          .onPressed!;
      first();
      second();
      await tester.pumpAndSettle();
      expect(
        routes.pushes,
        2,
        reason: 'Initial lobby plus exactly one child route',
      );
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      final again = tester
          .widget<ButtonStyleButton>(find.byKey(Key(actions[0])))
          .onPressed!;
      again();
      await tester.pumpAndSettle();
      expect(
        routes.pushes,
        3,
        reason: 'The guard must release after returning',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
