import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:ludo_lovers/src/features/home/home_screen.dart';
import 'package:ludo_lovers/src/features/home/home_storage_controller.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';
import 'package:ludo_lovers/src/game/domain/player_color.dart';
import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';

class FakeHomeStorage implements HomeStorage {
  SavedMatch? saved =
      SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 17);
  bool failMatch = false, failNames = false, failClear = false;
  int clears = 0;
  final refreshes = <bool>[];
  Future<SavedMatch?> Function()? read;
  Future<void> Function()? remove;
  @override
  Future<SavedMatch?> loadMatch({bool refresh = false}) async {
    refreshes.add(refresh);
    if (failMatch) throw StateError('storage unavailable');
    return read == null ? saved : await read!();
  }

  @override
  Future<Map<PlayerColor, String>> loadNames() async {
    if (failNames) throw StateError('storage unavailable');
    return {PlayerColor.orange: 'Élan'};
  }

  @override
  Future<void> clearMatch() async {
    clears++;
    if (failClear) throw StateError('removal rejected');
    if (remove != null) await remove!();
    saved = null;
  }
}

const capture = Key('home_recovery_capture');
Future<void> mount(WidgetTester tester, FakeHomeStorage storage) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: capture,
      child: Builder(
        builder: (context) {
          final app = const LudoLoversApp().build(context) as MaterialApp;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: app.theme,
            home: HomeScreen(storage: storage),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadSdkFonts);
  test('late reads cannot replace a newer saved snapshot', () async {
    final source = FakeHomeStorage();
    final first = Completer<SavedMatch?>(), second = Completer<SavedMatch?>();
    var calls = 0;
    source.read = () => ++calls == 1 ? first.future : second.future;
    final controller = HomeStorageController(storage: source);
    addTearDown(controller.dispose);
    await controller.refreshNames();
    final a = controller.refreshMatch(), b = controller.refreshMatch();
    final newer =
        SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 99);
    second.complete(newer);
    await b;
    first.complete(source.saved);
    await a;
    expect(controller.savedMatch!.aiSeed, 99);
    expect(controller.ready, isTrue);
    expect(source.clears, 0);
  });
  test('disposed reads do not notify or mutate restored data', () async {
    final source = FakeHomeStorage(), pending = Completer<SavedMatch?>();
    source.read = () => pending.future;
    final controller = HomeStorageController(storage: source);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final load = controller.refreshMatch();
    controller.dispose();
    final before = notifications;
    pending.complete(source.saved);
    await load;
    expect(notifications, before);
    expect(controller.savedMatch, isNull);
  });
  testWidgets('exiting during an unresolved read cancels lobby deadlines',
      (tester) async {
    final source = FakeHomeStorage();
    final pending = Completer<SavedMatch?>();
    source.read = () => pending.future;
    await mount(tester, source);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
    pending.completeError(StateError('late platform failure'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('timed-out read is retryable and its late result cannot win',
      (tester) async {
    final source = FakeHomeStorage();
    final pending = Completer<SavedMatch?>();
    source.read = () => pending.future;
    await mount(tester, source);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('retry_home_storage')), findsOneWidget);
    expect(source.clears, 0);
    source.read = null;
    await tap(tester, 'retry_home_storage');
    pending.complete(
      SavedMatch(game: LudoGame.initial(), aiPlayers: {}, aiSeed: 99),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resume_saved_match')), findsOneWidget);
    expect(find.byKey(const Key('home_storage_status')), findsNothing);
    await tap(tester, 'discard_saved_match');
    await tap(tester, 'cancel_discard_saved_match');
    expect(source.saved!.aiSeed, 17);
  });

  for (final namesFailure in [false, true]) {
    testWidgets(
        'lobby recovers ${namesFailure ? 'names' : 'saved-match'} reads without clearing data',
        (tester) async {
      final source = FakeHomeStorage()
        ..failMatch = !namesFailure
        ..failNames = namesFailure;
      await mount(tester, source);
      expect(find.byKey(const Key('retry_home_storage')), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('open_game_setup')))
            .onPressed,
        isNull,
      );
      expect(source.clears, 0);
      expect(tester.takeException(), isNull);
      source.failMatch = source.failNames = false;
      await tap(tester, 'retry_home_storage');
      expect(find.byKey(const Key('home_storage_status')), findsNothing);
      expect(find.byKey(const Key('resume_saved_match')), findsOneWidget);
      expect(find.text('Élan'), findsOneWidget);
      expect(source.saved!.aiSeed, 17);
      expect(source.clears, 0);
    });
  }
  testWidgets('discard requires confirmation and preserves names on success',
      (tester) async {
    final source = FakeHomeStorage();
    await mount(tester, source);
    await tap(tester, 'discard_saved_match');
    expect(source.clears, 0);
    await tap(tester, 'cancel_discard_saved_match');
    expect(source.clears, 0);
    expect(source.saved, isNotNull);
    await tap(tester, 'discard_saved_match');
    await tap(tester, 'confirm_discard_saved_match');
    expect(source.clears, 1);
    expect(find.byKey(const Key('resume_saved_match')), findsNothing);
    expect(find.text('Élan'), findsOneWidget);
  });
  testWidgets('rejected discard retains snapshot and requires a fresh recheck',
      (tester) async {
    final source = FakeHomeStorage()..failClear = true;
    await mount(tester, source);
    await tap(tester, 'discard_saved_match');
    await tap(tester, 'confirm_discard_saved_match');
    expect(source.saved, isNotNull);
    expect(source.clears, 1);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('resume_saved_match')))
          .onPressed,
      isNull,
    );
    await tap(tester, 'retry_home_storage');
    expect(source.refreshes.last, isTrue);
    expect(source.clears, 1);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('resume_saved_match')))
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('slow deletion stays guarded until the actual acknowledgement',
      (tester) async {
    final source = FakeHomeStorage(), pending = Completer<void>();
    source.remove = () => pending.future;
    await mount(tester, source);
    await tap(tester, 'discard_saved_match');
    await tap(tester, 'confirm_discard_saved_match');
    await tester.pump(const Duration(seconds: 9));
    expect(find.textContaining('Storage is taking longer'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('open_game_setup')))
          .onPressed,
      isNull,
    );
    expect(find.byKey(const Key('retry_home_storage')), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resume_saved_match')), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('open_game_setup')))
          .onPressed,
      isNotNull,
    );
    expect(source.clears, 1);
  });
  for (final scale in [1.0, 2.0]) {
    for (final size in const [
      Size(320, 640),
      Size(360, 800),
      Size(393, 873),
      Size(430, 932),
    ]) {
      testWidgets('recovery and confirmation fit $size at $scale text',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final source = FakeHomeStorage()..failMatch = true;
        await mount(tester, source);
        await tester
            .ensureVisible(find.byKey(const Key('home_storage_status')));
        final key =
            '${size.width.toInt()}x${size.height.toInt()}-${(scale * 100).toInt()}';
        await captureArtifact(tester, 'home-recovery-$key', key: capture);
        expect(tester.takeException(), isNull);
        source.failMatch = false;
        await tap(tester, 'retry_home_storage');
        await tap(tester, 'discard_saved_match');
        await captureArtifact(
          tester,
          'home-discard-confirm-$key',
          key: capture,
        );
        expect(tester.takeException(), isNull);
        await tap(tester, 'cancel_discard_saved_match');
        expect(source.clears, 0);
      });
    }
  }
}
