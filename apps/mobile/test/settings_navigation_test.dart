import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/settings/settings_screen.dart';
import 'package:ludo_lovers/src/features/settings/feedback_settings_controller.dart';
import 'package:ludo_lovers/src/features/help/local_play_guide_screen.dart';
import 'package:ludo_lovers/src/game/domain/feedback_preferences.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'support/wait_for_board_artwork.dart';
import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';
import 'support/settings_navigation.dart';
import 'package:ludo_lovers/src/features/setup/game_setup_screen.dart';
import 'package:ludo_lovers/src/features/onboarding/onboarding_screen.dart';
import 'package:ludo_lovers/src/features/home/home_storage_controller.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';

class _Routes extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

class _UnavailableStorage implements HomeStorage {
  @override
  Future<SavedMatch?> loadMatch({bool refresh = false}) async =>
      throw StateError('disk');
  @override
  Future<Map<PlayerColor, String>> loadNames() async => {};
  @override
  Future<void> clearMatch() async => throw StateError('disk');
}

void main() {
  setUpAll(loadSdkFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  void viewport(WidgetTester tester, Size size, {double scale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  testWidgets(
      'settings and nested destinations have one route and safe stale callbacks',
      (tester) async {
    viewport(tester, const Size(393, 873));
    final routes = _Routes();
    await tester.pumpWidget(
      MaterialApp(navigatorObservers: [routes], home: const HomeScreen()),
    );
    await tester.pumpAndSettle();
    final open = tester
        .widget<IconButton>(find.byKey(const Key('open_app_settings')))
        .onPressed!;
    open();
    open();
    await tester.pumpAndSettle();
    expect(routes.pushes, 2);
    final rules =
        tester.widget<ListTile>(find.byKey(const Key('settings_rules'))).onTap!;
    final guide =
        tester.widget<ListTile>(find.byKey(const Key('settings_guide'))).onTap!;
    rules();
    guide();
    await tester.pumpAndSettle();
    expect(routes.pushes, 3);
    expect(find.byType(LocalPlayGuideScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(LocalPlayGuideScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_back')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    rules();
    await tester.pumpAndSettle();
    expect(
      routes.pushes,
      3,
      reason: 'Disposed settings cannot open another route',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'lobby settings persist into resumed match without changing its save',
      (tester) async {
    viewport(tester, const Size(393, 873));
    final saved =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
    SharedPreferences.setMockInitialValues(
      {'saved_local_match_v1': saved.encode()},
    );
    await tester.pumpWidget(const LudoLoversApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_app_settings')));
    await tester.pumpAndSettle();
    for (final key in ['game_haptics', 'game_reduce_motion']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('settings_back')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('saved_local_match_v1'), saved.encode());
    final resume = find.byKey(const Key('resume_saved_match'));
    await tester.ensureVisible(resume);
    await tester.tap(resume);
    await tester.pumpAndSettle();
    await waitForBoardArtwork(tester);
    await tester.tap(find.byKey(const Key('more_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Game feedback'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('game_haptics')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('game_reduce_motion')))
          .value,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('load and save failures remain actionable in live settings',
      (tester) async {
    viewport(tester, const Size(320, 640));
    var failsLoad = true;
    var failsSave = true;
    final controller = FeedbackSettingsController(
      load: () async {
        if (failsLoad) throw StateError('read');
        return const FeedbackPreferences();
      },
      save: (_) async {
        if (failsSave) throw StateError('write');
      },
    );
    await tester
        .pumpWidget(MaterialApp(home: SettingsScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_storage_error')), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('game_sound')))
          .onChanged,
      isNull,
    );
    failsLoad = false;
    await tester.tap(find.byKey(const Key('settings_retry')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('game_reduce_motion')));
    await tester.tap(find.byKey(const Key('game_reduce_motion')));
    await tester.pumpAndSettle();
    expect(controller.saveFailed, isTrue);
    failsSave = false;
    await tester.ensureVisible(find.byKey(const Key('settings_retry')));
    await tester.tap(find.byKey(const Key('settings_retry')));
    await tester.pumpAndSettle();
    expect(controller.value.reduceMotion, isTrue);
    expect(find.byKey(const Key('settings_storage_error')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'installed settings round-trip fixture preserves lobby and preferences',
      (tester) async {
    viewport(tester, const Size(393, 873));
    await tester.pumpWidget(const LudoLoversApp());
    await tester.pumpAndSettle();
    await verifySettingsRoundTrip(tester);
  });

  testWidgets('settings cannot bypass the lobby storage recovery gate',
      (tester) async {
    viewport(tester, const Size(393, 873));
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(storage: _UnavailableStorage())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_app_settings')));
    await tester.pumpAndSettle();
    final players = find.byKey(const Key('settings_player_setup'));
    expect(tester.widget<ListTile>(players).onTap, isNull);
    expect(
      tester.widget<ListTile>(find.byKey(const Key('settings_rules'))).onTap,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('setup, guide and licenses return to the same settings screen',
      (tester) async {
    viewport(tester, const Size(393, 873));
    await tester.pumpWidget(const LudoLoversApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_app_settings')));
    await tester.pumpAndSettle();
    final settings = tester.state(find.byType(SettingsScreen));
    for (final destination in [
      ('settings_player_setup', GameSetupScreen),
      ('settings_guide', OnboardingScreen),
      ('settings_licenses', LicensePage),
    ]) {
      final tile = find.byKey(Key(destination.$1));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(destination.$2), findsOneWidget);
      if (destination.$1 == 'settings_guide') {
        await tester.tap(find.byKey(const Key('skip_onboarding')));
      } else {
        await tester.pageBack();
      }
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(SettingsScreen)), same(settings));
    }
    expect(tester.takeException(), isNull);
  });

  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(393, 873),
    Size(430, 932),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'settings real fonts, safe areas and ${scale * 100}% text at $size',
          (tester) async {
        viewport(tester, size, scale: scale);
        const boundary = Key('settings_capture');
        await tester.pumpWidget(
          const RepaintBoundary(key: boundary, child: LudoLoversApp()),
        );
        await tester.pumpAndSettle();
        final dimensions =
            '${size.width.toInt()}x${size.height.toInt()}-${(scale * 100).toInt()}';
        expect(
          tester.getSize(find.byKey(const Key('open_app_settings'))).width,
          greaterThanOrEqualTo(48),
        );
        await tester.tap(find.byKey(const Key('open_app_settings')));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byKey(const Key('game_sound'))).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(const Key('settings_back'))).height,
          greaterThanOrEqualTo(48),
        );
        await captureArtifact(
          tester,
          'settings-top-$dimensions',
          key: boundary,
        );
        final destination = find.byKey(const Key('settings_licenses'));
        await tester.ensureVisible(destination);
        await tester.pumpAndSettle();
        expect(tester.getSize(destination).height, greaterThanOrEqualTo(48));
        await captureArtifact(
          tester,
          'settings-help-$dimensions',
          key: boundary,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
