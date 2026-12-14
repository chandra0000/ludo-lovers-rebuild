import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'src/app.dart';
import 'src/startup_frame_gate.dart';
import 'src/portrait_orientation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Dart SDK — local dice compatibility'],
      await rootBundle.loadString('assets/licenses/dart-sdk-mwc-LICENSE'),
    );
  });
  await configurePortraitOrientation();
  final firstFrame = StartupFrameGate(WidgetsBinding.instance);
  runApp(LudoLoversApp(onFirstViewReady: firstFrame.release));
}
