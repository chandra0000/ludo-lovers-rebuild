import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/match/match_screen.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/saved_match_store.dart';

import 'support/wait_for_board_artwork.dart';

void main() {
  testWidgets(
      'real lobby resume continues human dice instead of restarting the seed',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final reference = math.Random(17);
    final firstValue = reference.nextInt(6) + 1;
    final secondValue = reference.nextInt(6) + 1;
    expect(
      firstValue,
      isNot(secondValue),
      reason: 'Fixed regression fixture must distinguish stream positions',
    );
    const store = SavedMatchStore();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
    await tester.pumpWidget(const MaterialApp(home: MatchScreen(aiSeed: 17)));
    await waitForBoardArtwork(tester);
    await tester.tap(find.byKey(const Key('roll_dice')));
    await tester.pump();
    expect((await store.load())!.game.diceValue, firstValue);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final saved = (await store.load())!;
    expect(saved.game.diceValue, isNull);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    final resume = find.byKey(const Key('resume_saved_match'));
    await tester.ensureVisible(resume);
    await tester.tap(resume);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MatchScreen), findsOneWidget);
    await waitForBoardArtwork(tester);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const Key('roll_dice')));
    await tester.tap(find.byKey(const Key('roll_dice')));
    await tester.pump();
    final next = (await store.load())!;
    expect(next.game.stateVersion, saved.game.stateVersion + 1);
    expect(next.game.diceValue, secondValue);
    expect(tester.takeException(), isNull);
  });
}
