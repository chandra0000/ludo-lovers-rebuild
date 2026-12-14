import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/architecture_import_graph.dart';

void main() {
  test('pure engine directives exclude platform and presentation dependencies',
      () {
    expect(
      ArchitectureImportGraph.read(Directory('lib')).engineViolations(),
      isEmpty,
    );
  });

  test('production imports and exports have no circular dependencies', () {
    expect(ArchitectureImportGraph.read(Directory('lib')).cycles(), isEmpty);
  });

  for (final directive in [
    "import 'dart:ui';",
    "export 'dart:ui';",
    "import 'dart:math' if (dart.library.ui) 'package:flutter/widgets.dart';",
    "export 'dart:math' if (dart.library.ui) 'package:flame/game.dart';",
    "import 'package:ludo_lovers/src/features/home/home_screen.dart';",
    "part '../../features/home/view.dart';",
    "import '../../../../outside.dart';",
  ]) {
    test('boundary guard rejects $directive', () {
      final graph =
          ArchitectureImportGraph({'src/game/domain/example.dart': directive});
      expect(graph.engineViolations(), hasLength(1));
    });
  }

  test('comments and strings cannot create fake dependencies', () {
    final graph = ArchitectureImportGraph({
      'src/game/domain/example.dart': '''
// import 'package:flutter/widgets.dart';
import 'dart:math';
const text = "export 'dart:ui';";
''',
    });
    expect(graph.engineViolations(), isEmpty);
  });

  test('cycle guard follows package aliases and conditional export branches',
      () {
    final graph = ArchitectureImportGraph({
      'a.dart': "import 'package:ludo_lovers/b.dart';",
      'b.dart': "export 'dart:math' if (dart.library.ui) 'a.dart';",
    });
    expect(graph.cycles(), [
      ['a.dart', 'b.dart', 'a.dart'],
    ]);
  });

  test('part ownership does not produce a false import cycle', () {
    final graph = ArchitectureImportGraph({
      'a.dart': "part 'part.dart';",
      'part.dart': "part of 'a.dart';",
    });
    expect(graph.cycles(), isEmpty);
  });
}
