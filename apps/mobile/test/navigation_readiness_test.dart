import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/navigation_readiness.dart';

void main() {
  testWidgets(
      'waits for forward/reverse routes while decoration keeps animating',
      (tester) async {
    final navigation = NavigationReadiness();
    final key = GlobalKey<NavigatorState>();
    final decoration = AnimationController(
      vsync: tester,
      duration: const Duration(milliseconds: 100),
    )..repeat();
    late MaterialPageRoute<void> detail;
    try {
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          navigatorObservers: [navigation],
          builder: (context, child) => Stack(
            children: [
              child!,
              Positioned(
                right: 0,
                top: 0,
                child: RotationTransition(
                  turns: decoration,
                  child: const Icon(Icons.star),
                ),
              ),
            ],
          ),
          home: Scaffold(
            body: TextButton(
              onPressed: () {
                detail = MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Detail')),
                );
                unawaited(key.currentState!.push(detail));
              },
              child: const Text('Next'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Next'));
      await navigation.wait(tester);
      expect(detail.animation!.status, AnimationStatus.completed);
      expect(find.text('Detail'), findsOneWidget);
      expect(decoration.isAnimating, isTrue);
      final before = decoration.value;
      await tester.pump(const Duration(milliseconds: 20));
      expect(decoration.value, isNot(before));
      key.currentState!.pop();
      await navigation.wait(tester);
      expect(find.text('Detail'), findsNothing);
      expect(find.text('Next'), findsOneWidget);
    } finally {
      decoration.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('route readiness avoids frame-rate polling during transitions',
      (tester) async {
    final navigation = NavigationReadiness();
    final key = GlobalKey<NavigatorState>();
    var transitionBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        navigatorObservers: [navigation],
        home: const Scaffold(body: Text('Home')),
      ),
    );
    final route = PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => const Scaffold(body: Text('Detail')),
      transitionsBuilder: (_, animation, __, child) {
        transitionBuilds++;
        return FadeTransition(opacity: animation, child: child);
      },
    );
    unawaited(key.currentState!.push(route));
    await navigation.wait(tester);
    expect(route.animation!.status, AnimationStatus.completed);
    expect(find.text('Detail'), findsOneWidget);
    expect(transitionBuilds, lessThanOrEqualTo(12));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('waits for actual scroll geometry before returning',
      (tester) async {
    final navigation = NavigationReadiness();
    final scroll = ScrollController();
    try {
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navigation],
          home: Scaffold(
            body: ListView.builder(
              controller: scroll,
              itemCount: 100,
              itemBuilder: (_, i) =>
                  SizedBox(height: 72, child: Text('Row $i')),
            ),
          ),
        ),
      );
      unawaited(
        scroll.animateTo(
          500,
          duration: const Duration(milliseconds: 500),
          curve: Curves.linear,
        ),
      );
      await navigation.wait(tester);
      expect(scroll.offset, closeTo(500, .01));
      expect(scroll.position.isScrollingNotifier.value, isFalse);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      scroll.dispose();
    }
  });

  testWidgets('a stuck route still fails the unchanged ten-second bound',
      (tester) async {
    final navigation = NavigationReadiness();
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        navigatorObservers: [navigation],
        home: const Scaffold(body: Text('Home')),
      ),
    );
    unawaited(
      key.currentState!.push(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(seconds: 20),
          pageBuilder: (_, __, ___) => const Scaffold(body: Text('Slow')),
        ),
      ),
    );
    final started = tester.binding.clock.now();
    TimeoutException? failure;
    try {
      await navigation.wait(tester);
    } on TimeoutException catch (error) {
      failure = error;
    }
    expect(failure, isNotNull);
    expect(
      tester.binding.clock.now().difference(started),
      const Duration(seconds: 10),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
