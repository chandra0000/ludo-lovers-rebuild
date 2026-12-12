import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/app.dart';
import 'package:ludo_lovers/src/features/match/match_dialogs.dart';

import 'support/capture_artifact.dart';
import 'support/load_sdk_fonts.dart';

void main() {
  setUpAll(loadSdkFonts);
  const label = String.fromEnvironment(
    'CONFIRMATION_CAPTURE_LABEL',
    defaultValue: 'after',
  );
  const boundary = Key('confirmation_capture');
  testWidgets('exit confirmation retains branded text and 48dp controls',
      (tester) async {
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          final app = const LudoLoversApp().build(context) as MaterialApp;
          return MaterialApp(
            theme: app.theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: FilledButton(
                  onPressed: () =>
                      MatchDialogs.confirmExit(context, saved: true),
                  child: const Text('Open'),
                ),
              ),
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final stay = find.text('STAY');
    expect(
      DefaultTextStyle.of(tester.element(stay)).style.fontFamily,
      'Nunito',
    );
    final leave = find.widgetWithText(FilledButton, 'LEAVE');
    final cancel = find.widgetWithText(TextButton, 'STAY');
    expect(tester.getSize(leave).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });
  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(393, 873),
    Size(430, 932),
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final scenario in ['saved-exit', 'unsaved-exit', 'restart']) {
        testWidgets('$scenario at $size and $scale text', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          bool? result;
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: Builder(
                builder: (context) {
                  final app =
                      const LudoLoversApp().build(context) as MaterialApp;
                  return MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: app.theme,
                    home: Scaffold(
                      body: Builder(
                        builder: (context) => Center(
                          child: FilledButton(
                            key: const Key('open_confirmation'),
                            onPressed: () async {
                              result = scenario == 'restart'
                                  ? await MatchDialogs.confirmRestart(
                                      context,
                                    )
                                  : await MatchDialogs.confirmExit(
                                      context,
                                      saved: scenario == 'saved-exit',
                                    );
                            },
                            child: const Text('Open confirmation'),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.tap(find.byKey(const Key('open_confirmation')));
          await tester.pumpAndSettle();
          final dimensions =
              '${size.width.toInt()}x${size.height.toInt()}-${(scale * 100).toInt()}';
          await captureArtifact(
            tester,
            'confirmation-$label-$scenario-$dimensions',
            key: boundary,
          );
          expect(tester.takeException(), isNull);
          final cancel = find.widgetWithText(
            TextButton,
            scenario == 'restart' ? 'CANCEL' : 'STAY',
          );
          await tester.ensureVisible(cancel);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(result, isFalse);
          expect(find.byType(AlertDialog), findsNothing);
        });
      }
    }
  }
}
