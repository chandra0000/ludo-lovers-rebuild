import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keep accessibility enabled before testWidgets records its handle baseline.
/// Native iOS accessibility can activate after the first text field is focused.
/// A suite-owned platform request avoids mistaking that request for a test leak.
/// Individual test-owned handles remain subject to Flutter's leak verification.
VoidCallback enableSuiteSemantics(TestWidgetsFlutterBinding binding) {
  binding.platformDispatcher.semanticsEnabledTestValue = true;
  return binding.platformDispatcher.clearSemanticsEnabledTestValue;
}
