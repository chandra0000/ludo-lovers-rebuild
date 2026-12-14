import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

/// Parses real directives, including every conditional import/export branch.
class ArchitectureImportGraph {
  ArchitectureImportGraph(Map<String, String> sources) {
    for (final entry in sources.entries) {
      final unit = parseString(content: entry.value).unit;
      units[entry.key] = unit;
      final dependencies = <String>{};
      final references = <String>{};
      final parts = <String>{};
      void add(
        StringLiteral literal, {
        bool dependency = true,
        bool part = false,
      }) {
        final uri = literal.stringValue;
        if (uri == null) throw StateError('Nonliteral URI in ${entry.key}');
        final target = resolve(entry.key, uri);
        references.add(target);
        if (dependency) dependencies.add(target);
        if (part) parts.add(target);
      }

      for (final directive in unit.directives) {
        if (directive is ImportDirective) {
          add(directive.uri);
          for (final branch in directive.configurations) {
            add(branch.uri);
          }
        } else if (directive is ExportDirective) {
          add(directive.uri);
          for (final branch in directive.configurations) {
            add(branch.uri);
          }
        } else if (directive is PartDirective) {
          add(directive.uri, part: true);
        } else if (directive is PartOfDirective && directive.uri != null) {
          add(directive.uri!, dependency: false);
        }
      }
      edges[entry.key] = dependencies;
      targets[entry.key] = references;
      partTargets[entry.key] = parts;
    }
  }

  factory ArchitectureImportGraph.read(Directory directory) {
    final root = directory.absolute;
    return ArchitectureImportGraph({
      for (final file in root
          .listSync(recursive: true, followLinks: false)
          .whereType<File>())
        if (file.path.endsWith('.dart'))
          file.path.substring(root.path.length + 1).replaceAll('\\', '/'):
              file.readAsStringSync(),
    });
  }

  final edges = <String, Set<String>>{};
  final targets = <String, Set<String>>{};
  final units = <String, CompilationUnit>{};
  final partTargets = <String, Set<String>>{};
  static final _root = Uri.parse('file:///architecture/lib/');

  static String resolve(String source, String target) {
    if (target.startsWith('package:ludo_lovers/')) {
      return resolve('', target.substring('package:ludo_lovers/'.length));
    }
    final uri = Uri.parse(target);
    if (uri.hasScheme) return target;
    final resolved = _root.resolve(source).resolveUri(uri).toString();
    return resolved.startsWith(_root.toString())
        ? resolved.substring(_root.toString().length)
        : 'outside:$resolved';
  }

  List<String> engineViolations() {
    bool domain(String path) => path.startsWith('src/game/domain/');
    bool application(String path) => path.startsWith('src/game/application/');
    String? engineLayer(String path) => domain(path)
        ? 'domain'
        : application(path)
            ? 'application'
            : null;
    const allowedSdk = {
      'dart:async',
      'dart:collection',
      'dart:convert',
      'dart:core',
      'dart:math',
      'dart:typed_data',
    };
    const readOnlyViews = {
      'src/features/match/match_board_scene.dart',
      'src/features/match/match_dice_presentation.dart',
      'src/features/match/match_status_presentation.dart',
    };
    return [
      for (final entry in targets.entries)
        if (readOnlyViews.contains(entry.key))
          for (final target in entry.value)
            if (target.startsWith('src/game/application/') ||
                target.startsWith('src/game/infrastructure/') ||
                target.endsWith('/match_command_controller.dart') ||
                target.endsWith('/match_turn_coordinator.dart') ||
                target.endsWith('/match_persistence_controller.dart'))
              '${entry.key}: read-only view depends on authority or storage: $target',
      for (final entry in partTargets.entries)
        for (final target in entry.value)
          if (engineLayer(entry.key) != engineLayer(target))
            '${entry.key}: part crosses an engine layer boundary: $target',
      for (final entry in targets.entries)
        if (entry.key.contains('/domain/') && !domain(entry.key))
          '${entry.key}: domain code must use the canonical pure engine path',
      for (final entry in targets.entries)
        for (final target in entry.value)
          if (!Uri.parse(target).hasScheme && !units.containsKey(target))
            '${entry.key}: missing local dependency $target',
      for (final entry in targets.entries)
        if (entry.key.startsWith('src/game/infrastructure/'))
          for (final target in entry.value)
            if (target.startsWith('src/features/') ||
                target.startsWith('src/game/presentation/') ||
                target.startsWith('features/game/presentation/'))
              '${entry.key}: storage depends on presentation $target',
      for (final entry in targets.entries)
        if (domain(entry.key) || application(entry.key))
          for (final target in entry.value)
            if (!(allowedSdk.contains(target) ||
                target == 'package:characters/characters.dart' ||
                domain(target) ||
                application(entry.key) && application(target)))
              '${entry.key} depends outside its engine layer: $target',
    ];
  }

  Map<String, List<String>> duplicatePublicTypes() {
    final declarations = <String, List<String>>{};
    for (final entry in units.entries) {
      for (final declaration in entry.value.declarations) {
        final name = switch (declaration) {
          ClassDeclaration d => d.name.lexeme,
          EnumDeclaration d => d.name.lexeme,
          MixinDeclaration d => d.name.lexeme,
          _ => null,
        };
        if (name != null && !name.startsWith('_')) {
          declarations.putIfAbsent(name, () => []).add(entry.key);
        }
      }
    }
    return Map.fromEntries(
      declarations.entries.where((e) => e.value.length > 1),
    );
  }

  List<List<String>> cycles() {
    final visited = <String>{};
    final active = <String>[];
    final result = <List<String>>[];
    void visit(String source) {
      final index = active.indexOf(source);
      if (index >= 0) {
        result.add([...active.skip(index), source]);
        return;
      }
      if (!visited.add(source)) return;
      active.add(source);
      for (final target in edges[source]!) {
        if (edges.containsKey(target)) visit(target);
      }
      active.removeLast();
    }

    for (final source in edges.keys) {
      visit(source);
    }
    return result;
  }
}
