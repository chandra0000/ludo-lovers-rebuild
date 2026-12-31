import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/settings/settings_screen.dart';
import 'package:ludo_lovers/src/features/help/local_play_guide_screen.dart';
import 'package:ludo_lovers/src/game/infrastructure/persistence/feedback_preferences_store.dart';

/// Shared widget/installed navigation; restores preferences before gameplay.
Future<void> verifySettingsRoundTrip(
  WidgetTester tester, {
  Future<void> Function(String)? capture,
}) async {
  final lobby = tester.state(find.byType(HomeScreen));
  const store = FeedbackPreferencesStore();
  final initial = await store.load();
  final entry = find.byKey(const Key('open_app_settings'));
  await tester.ensureVisible(entry);
  await tester.tap(entry);
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);
  final settings = tester.state(find.byType(SettingsScreen));
  for (final key in ['game_haptics', 'game_reduce_motion']) {
    final tile = find.byKey(Key(key));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }
  final changed = await store.load();
  expect(changed.haptics, !initial.haptics);
  expect(changed.reduceMotion, !initial.reduceMotion);
  await tester.scrollUntilVisible(
    find.byKey(const Key('game_sound')),
    -180,
    scrollable: find.descendant(
      of: find.byKey(const Key('settings_scroll')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await capture?.call('native-app-settings');
  for (final key in ['game_haptics', 'game_reduce_motion']) {
    final tile = find.byKey(Key(key));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }
  expect((await store.load()).toJson(), initial.toJson());
  final rules = find.byKey(const Key('settings_rules'));
  await tester.ensureVisible(rules);
  await tester.pumpAndSettle();
  await capture?.call('native-app-settings-help');
  await tester.tap(rules);
  await tester.pumpAndSettle();
  expect(find.byType(LocalPlayGuideScreen), findsOneWidget);
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(tester.state(find.byType(SettingsScreen)), same(settings));
  await tester.tap(find.byKey(const Key('settings_back')));
  await tester.pumpAndSettle();
  expect(tester.state(find.byType(HomeScreen)), same(lobby));
  expect(tester.takeException(), isNull);
}
