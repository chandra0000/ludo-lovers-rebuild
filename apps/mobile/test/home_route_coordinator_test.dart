import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/features/home/home_route_coordinator.dart';

void main() {
  test('one route remains exclusive through its asynchronous return reload',
      () async {
    final coordinator = HomeRouteCoordinator();
    final returned = Completer<void>();
    final reloaded = Completer<void>();
    var openings = 0;
    final first = coordinator.open(() async {
      openings++;
      await returned.future;
      await reloaded.future;
    });
    await coordinator.open(() async {
      openings++;
    });
    returned.complete();
    await Future<void>.delayed(Duration.zero);
    await coordinator.open(() async {
      openings++;
    });
    expect(openings, 1);
    reloaded.complete();
    await first;
    await coordinator.open(() async {
      openings++;
    });
    expect(openings, 2);
    coordinator.dispose();
  });

  test('a failed route releases the guard and retains its error', () async {
    final coordinator = HomeRouteCoordinator();
    await expectLater(
      coordinator.open(() async => throw StateError('route failed')),
      throwsStateError,
    );
    var opened = false;
    await coordinator.open(() async {
      opened = true;
    });
    expect(opened, isTrue);
    coordinator.dispose();
  });

  test('disposal rejects late actions without interrupting the active future',
      () async {
    final coordinator = HomeRouteCoordinator();
    final pending = Completer<void>();
    final first = coordinator.open(() => pending.future);
    coordinator.dispose();
    pending.complete();
    await first;
    var opened = false;
    await coordinator.open(() async {
      opened = true;
    });
    expect(opened, isFalse);
  });
}
