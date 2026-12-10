import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/suite_semantics.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late VoidCallback restoreSemantics;
  setUpAll(() => restoreSemantics = enableSuiteSemantics(binding));
  tearDownAll(() => restoreSemantics());

  testWidgets('native semantics notifications do not add a late handle', (
    tester,
  ) async {
    expect(binding.platformDispatcher.semanticsEnabled, isTrue);
    final baseline = binding.debugOutstandingSemanticsHandles;
    expect(baseline, greaterThanOrEqualTo(2));
    for (var notification = 0; notification < 3; notification++) {
      binding.platformDispatcher.onSemanticsEnabledChanged?.call();
      await tester.pump();
      expect(binding.debugOutstandingSemanticsHandles, baseline);
    }
    final owned = tester.ensureSemantics();
    expect(binding.debugOutstandingSemanticsHandles, baseline + 1);
    owned.dispose();
    expect(binding.debugOutstandingSemanticsHandles, baseline);
  });

  testWidgets('following test retains accessibility without leaked handles', (
    tester,
  ) async {
    expect(binding.platformDispatcher.semanticsEnabled, isTrue);
    expect(binding.debugOutstandingSemanticsHandles, 2);
    await tester.pumpWidget(
      Semantics(
        label: 'Ready',
        textDirection: TextDirection.ltr,
        child: const SizedBox(),
      ),
    );
    expect(find.bySemanticsLabel('Ready'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
