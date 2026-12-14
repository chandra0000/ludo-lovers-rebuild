import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/setup/game_setup_screen.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'support/wait_for_board_artwork.dart';

void main() {
  for (final seed in [17, 99]) {
    testWidgets(
        'accepted setup captures exactly one fresh seed $seed despite repeated taps',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: GameSetupScreen(
            seedFactory: () {
              calls++;
              return seed;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final start = find.byKey(const Key('start_local_match'));
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.tap(start);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(MatchScreen), findsOneWidget);
      await waitForBoardArtwork(tester);
      expect(tester.widget<MatchScreen>(find.byType(MatchScreen)).aiSeed, seed);
      expect(calls, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
