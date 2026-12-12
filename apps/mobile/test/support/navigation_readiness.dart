import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wait for input geometry, rather than every decorative animation in the app.
/// Used only by the shared widget/installed navigation acceptance fixture.
class NavigationReadiness extends NavigatorObserver {
  final _routes = <TransitionRoute<dynamic>>{};

  void _track(Route<dynamic>? route) {
    if (route is TransitionRoute<dynamic>) _routes.add(route);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _track(route);
    _track(previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _track(route);
    _track(previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _track(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _routes.remove(oldRoute);
    _track(newRoute);
  }

  bool _moving(TransitionRoute<dynamic> route) =>
      [route.animation?.status, route.secondaryAnimation?.status].any(
        (status) =>
            status == AnimationStatus.forward ||
            status == AnimationStatus.reverse,
      );

  Future<void> wait(
    WidgetTester tester, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final deadline = tester.binding.clock.fromNowBy(timeout);
    var stableFrames = 0;
    while (stableFrames < 2) {
      final remaining = deadline.difference(tester.binding.clock.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException(
          'Navigation or scrolling did not finish',
          timeout,
        );
      }
      // Poll transitions at the standard pumpAndSettle cadence. Rendering a
      // test frame every 16 ms adds many synchronous platform round trips on
      // installed software renderers; it does not measure production FPS.
      final moving = _routes.any(_moving) ||
          tester.stateList<ScrollableState>(find.byType(Scrollable)).any(
                (state) => state.position.isScrollingNotifier.value,
              );
      final frame = Duration(milliseconds: moving ? 100 : 16);
      await tester.pump(remaining < frame ? remaining : frame);
      _routes.removeWhere((route) => !route.isActive && !_moving(route));
      final scrolling =
          tester.stateList<ScrollableState>(find.byType(Scrollable)).any(
                (state) => state.position.isScrollingNotifier.value,
              );
      stableFrames = _routes.any(_moving) || scrolling ? 0 : stableFrames + 1;
    }
  }
}
