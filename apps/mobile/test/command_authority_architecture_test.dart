import 'dart:io';
import 'dart:convert';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/architecture_import_graph.dart';
import 'support/command_authority_visitor.dart';

class _References extends RecursiveAstVisitor<void> {
  bool relevant = false;
  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (CommandAuthorityVisitor.transitions.contains(node.name) ||
        {'RollDiceCommand', 'MovePawnCommand', 'PassTurnCommand'}
            .contains(node.name)) {
      relevant = true;
    }
    super.visitSimpleIdentifier(node);
  }
}

void main() {
  late String sdkPath;
  setUpAll(() async {
    // flutter_tester is not the Dart SDK executable. Resolve the pinned SDK
    // from the actual Flutter package used by this checkout, on every host.
    final config = File('.dart_tool/package_config.json').absolute;
    final json = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
    final flutter = (json['packages'] as List)
        .cast<Map<String, dynamic>>()
        .singleWhere((p) => p['name'] == 'flutter');
    final root =
        Directory.fromUri(config.uri.resolve(flutter['rootUri'] as String));
    sdkPath = '${root.parent.parent.path}/bin/cache/dart-sdk';
    expect(
      File('$sdkPath/version').existsSync(),
      isTrue,
      reason: 'Missing pinned SDK: $sdkPath',
    );
  });
  test('resolved production authority uses one session dispatcher and factory',
      () async {
    final root = Directory('lib').absolute;
    final graph = ArchitectureImportGraph.read(root);
    final contexts =
        AnalysisContextCollection(includedPaths: [root.path], sdkPath: sdkPath);
    final violations = <String>[];
    try {
      for (final entry in graph.units.entries) {
        final references = _References();
        entry.value.accept(references);
        if (!references.relevant) continue;
        final path = '${root.path}/${entry.key}';
        final result = await contexts
            .contextFor(path)
            .currentSession
            .getResolvedUnit(path);
        expect(
          result,
          isA<ResolvedUnitResult>(),
          reason: 'Cannot resolve $path',
        );
        final visitor = CommandAuthorityVisitor(entry.key);
        (result as ResolvedUnitResult).unit.accept(visitor);
        violations.addAll(visitor.violations);
      }
    } finally {
      await contexts.dispose();
    }
    expect(violations, isEmpty);
  });

  test(
      'resolved guard rejects aliases, tearoffs, dynamic calls and constructor bypasses',
      () async {
    final root = Directory('test-artifacts').absolute
      ..createSync(recursive: true);
    final directory = root.createTempSync('authority-');
    final file = File('${directory.path}/fixture.dart')..writeAsStringSync('''
import 'package:ludo_lovers/src/game/domain/ludo_game.dart' as rules;
import 'package:ludo_lovers/src/game/application/match_session.dart';
void wrong(rules.LudoGame game, MatchSession session, MatchCommand command) {
  final alias = game;
  alias.roll(6);
  game.movePawn(0);
  game.passTurn();
  final roll = game.roll;
  roll(6);
  (game as dynamic).movePawn(0);
  final dynamicRoll = (game as dynamic).roll;
  dynamicRoll(6);
  session.execute(command);
  final dispatch = session.execute;
  dispatch(command);
  const construct = RollDiceCommand.new;
  construct(matchId: 'm', actorId: 'a', expectedStateVersion: 0, commandId: 'c', value: 6);
  const RollDiceCommand(matchId: 'm', actorId: 'a', expectedStateVersion: 0, commandId: 'c', value: 6);
}
class Presentation { void roll() {} }
void allowed(Presentation view, MatchCommandResult Function(MatchCommand) execute, MatchCommand command) {
  view.roll();
  execute(command);
}
extension Bypass on rules.LudoGame { void wrong() { roll(6); } }
''');
    AnalysisContextCollection? contexts;
    try {
      contexts = AnalysisContextCollection(
        includedPaths: [directory.path],
        sdkPath: sdkPath,
      );
      final result = await contexts
          .contextFor(file.path)
          .currentSession
          .getResolvedUnit(file.path);
      expect(result, isA<ResolvedUnitResult>());
      final visitor = CommandAuthorityVisitor('fixture.dart');
      (result as ResolvedUnitResult).unit.accept(visitor);
      expect(
        visitor.violations.where((v) => v.contains('LudoGame.')),
        hasLength(5),
      );
      expect(
        visitor.violations.where((v) => v.contains('untyped')),
        hasLength(2),
      );
      expect(
        visitor.violations.where((v) => v.contains('presentation dispatch')),
        hasLength(2),
      );
      expect(
        visitor.violations.where((v) => v.contains('construction')),
        hasLength(2),
      );
      expect(visitor.violations, hasLength(11));
    } finally {
      await contexts?.dispose();
      directory.deleteSync(recursive: true);
    }
  });
}
