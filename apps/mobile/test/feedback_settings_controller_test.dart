import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/features/settings/feedback_settings_controller.dart';
import 'package:ludo_lovers/src/game/domain/feedback_preferences.dart';

void main() {
  test('failed load keeps editing unavailable and can be retried', () async {
    var failing = true;
    var writes = 0;
    final controller = FeedbackSettingsController(
      load: () async {
        if (failing) throw StateError('unavailable');
        return const FeedbackPreferences(haptics: false);
      },
      save: (_) async {
        writes++;
      },
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.loadFailed, isTrue);
    expect(controller.ready, isFalse);
    await controller.change(const FeedbackPreferences(sound: true));
    expect(writes, 0);
    failing = false;
    await controller.load();
    expect(controller.ready, isTrue);
    expect(controller.value.haptics, isFalse);
    expect(controller.loadFailed, isFalse);
  });
  test('failed save remains visible and retries the chosen value', () async {
    var failing = true;
    final values = <FeedbackPreferences>[];
    final controller = FeedbackSettingsController(
      load: () async => const FeedbackPreferences(),
      save: (v) async {
        values.add(v);
        if (failing) throw StateError('disk');
      },
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.change(const FeedbackPreferences(reduceMotion: true));
    expect(controller.saveFailed, isTrue);
    expect(controller.hasSaved, isFalse);
    expect(controller.value.reduceMotion, isTrue);
    expect(controller.saving, isFalse);
    failing = false;
    await controller.retrySave();
    expect(controller.saveFailed, isFalse);
    expect(values.map((v) => v.reduceMotion), [true, true]);
    expect(controller.hasSaved, isTrue);
  });
  test('obsolete failure cannot replace newer success', () async {
    final old = Completer<void>();
    var calls = 0;
    final controller = FeedbackSettingsController(
      load: () async => const FeedbackPreferences(),
      save: (_) => ++calls == 1 ? old.future : Future<void>.value(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    final first = controller.change(const FeedbackPreferences(sound: true));
    await controller.change(const FeedbackPreferences(reduceMotion: true));
    old.completeError(StateError('obsolete failure'));
    await first;
    expect(controller.saveFailed, isFalse);
    expect(controller.value.reduceMotion, isTrue);
    expect(controller.saving, isFalse);
  });
  test('load and save completion after disposal never notify listeners',
      () async {
    final load = Completer<FeedbackPreferences>();
    final loading = FeedbackSettingsController(load: () => load.future);
    final wait = loading.load();
    loading.dispose();
    load.complete(const FeedbackPreferences());
    await wait;
    final save = Completer<void>();
    final writing = FeedbackSettingsController(
      load: () async => const FeedbackPreferences(),
      save: (_) => save.future,
    );
    await writing.load();
    final pending = writing.change(const FeedbackPreferences(sound: true));
    writing.dispose();
    save.completeError(StateError('late native failure'));
    await pending;
  });
}
