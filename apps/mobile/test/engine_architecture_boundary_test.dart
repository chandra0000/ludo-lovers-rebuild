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

  test('production public authorities have unique type names', () {
    expect(
      ArchitectureImportGraph.read(Directory('lib')).duplicatePublicTypes(),
      isEmpty,
    );
  });

  test('read-only board dice and status cannot import session authority', () {
    for (final view in [
      'match_board_scene',
      'match_dice_presentation',
      'match_status_presentation',
    ]) {
      final graph = ArchitectureImportGraph({
        'src/features/match/$view.dart':
            "import '../../game/application/match_session.dart';",
        'src/game/application/match_session.dart': '',
      });
      expect(graph.engineViolations(), hasLength(1));
    }
  });

  test('misplaced domain, storage backedges and missing imports fail closed',
      () {
    for (final sources in [
      {
        'features/game/domain/presenter.dart':
            "import 'package:riverpod/riverpod.dart';",
      },
      {
        'src/game/infrastructure/store.dart':
            "import '../../features/ui.dart';",
        'src/features/ui.dart': '',
      },
      {'src/game/domain/rules.dart': "import 'missing.dart';"},
    ]) {
      expect(ArchitectureImportGraph(sources).engineViolations(), hasLength(1));
    }
  });

  test('part ownership cannot smuggle presentation into canonical engine paths',
      () {
    final graph = ArchitectureImportGraph({
      'src/features/ui.dart': "library ui; part '../game/domain/part.dart';",
      'src/game/domain/part.dart': 'part of ui;',
    });
    expect(graph.engineViolations(), hasLength(1));
  });

  test('duplicate public authority fails while private helpers remain local',
      () {
    final graph = ArchitectureImportGraph({
      'a.dart': 'class MatchSession {} class _Helper {}',
      'b.dart': 'class MatchSession {} class _Helper {}',
    });
    expect(graph.duplicatePublicTypes(), {
      'MatchSession': ['a.dart', 'b.dart'],
    });
  });

  for (final directive in [
    "import 'dart:ui';",
    "export 'dart:ui';",
    "import 'dart:math' if (dart.library.ui) 'package:flutter/widgets.dart';",
    "export 'dart:math' if (dart.library.ui) 'package:flame/game.dart';",
    "import 'package:ludo_lovers/src/features/home/home_screen.dart';",
    "import '../../../../outside.dart';",
  ]) {
    test('boundary guard rejects $directive', () {
      final graph = ArchitectureImportGraph({
        'src/game/domain/example.dart': directive,
        'src/features/home/home_screen.dart': '',
        'src/features/home/view.dart': '',
      });
      expect(graph.engineViolations(), hasLength(1));
    });
  }

  test('engine cannot include a presentation part', () {
    final graph = ArchitectureImportGraph({
      'src/game/domain/example.dart': "part '../../features/home/view.dart';",
      'src/features/home/view.dart':
          "part of '../../game/domain/example.dart';",
    });
    expect(
      graph.engineViolations().where((v) => v.contains('part crosses')),
      hasLength(1),
    );
    expect(
      graph.engineViolations().where((v) => v.contains('depends outside')),
      hasLength(1),
    );
  });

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
