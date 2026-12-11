import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/local_mode_navigation.dart';

void main() {
  const expected = {
    LocalModeNavigationCase.localTwo: (
      'compatibility/2',
      'native-local-2-match'
    ),
    LocalModeNavigationCase.localThree: (
      'compatibility/3',
      'native-local-3-match'
    ),
    LocalModeNavigationCase.classicTwo: ('classic/2', 'native-classic-match'),
    LocalModeNavigationCase.quickThree: ('quick/3', 'native-quick-match'),
    LocalModeNavigationCase.teamUpFour: ('teamUp/4', 'native-team-up-match'),
    LocalModeNavigationCase.rememberedAiDifficulty: (
      'remembered-ai-difficulty',
      'native-preferred-ai-difficulty-setup'
    ),
  };
  for (final testCase in LocalModeNavigationCase.values) {
    testWidgets('isolated native scenario retains all checks: ${testCase.name}',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final captures = <String>[];
      final cases = <Map<String, dynamic>>[];
      await verifyLocalModeNavigation(
        tester,
        testCase: testCase,
        capture: (name) async => captures.add(name),
        trace: (line) {
          final event = jsonDecode(line.substring('LUDO_MODE_STAGE '.length))
              as Map<String, dynamic>;
          if (event['phase'] == 'case') cases.add(event);
        },
      );
      expect(
        cases.map((entry) => entry['scenario']),
        [expected[testCase]!.$1, expected[testCase]!.$1],
      );
      expect(cases.map((entry) => entry['outcome']), ['begin', 'complete']);
      expect(captures, [expected[testCase]!.$2]);
      expect(tester.takeException(), isNull);
    });
  }
}
