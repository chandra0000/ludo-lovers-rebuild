import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/local_mode_navigation.dart';

void main() {
  testWidgets('failed installed capture is traced and never advances to a roll',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final messages = <Map<String, dynamic>>[];
    StateError? failure;
    try {
      await verifyLocalModeNavigation(
        tester,
        trace: (message) {
          const prefix = 'LUDO_MODE_STAGE ';
          messages.add(
            jsonDecode(message.substring(prefix.length))
                as Map<String, dynamic>,
          );
        },
        capture: (_) async {
          throw StateError('capture did not complete');
        },
      );
    } on StateError catch (error) {
      failure = error;
    }
    expect(failure?.message, 'capture did not complete');
    final captures = messages.where((m) => m['phase'] == 'capture').toList();
    expect(captures.map((m) => m['outcome']), ['begin', 'failed']);
    expect(captures.last['scenario'], 'compatibility/2');
    expect(captures.last['durationMs'], greaterThanOrEqualTo(0));
    expect(
      messages.any((m) => (m['phase'] as String).contains('roll_dice')),
      isFalse,
    );
    expect(
      messages.where((m) => m['phase'] == 'case').map((m) => m['outcome']),
      ['begin'],
    );
    final times = messages.map((m) => m['elapsedMs'] as int).toList();
    expect(times, orderedEquals([...times]..sort()));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
