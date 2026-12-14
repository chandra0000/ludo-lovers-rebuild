import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

/// Parses real directives, including every conditional import/export branch.
class ArchitectureImportGraph {
  ArchitectureImportGraph(Map<String, String> sources) {
    for (final entry in sources.entries) {
      final dependencies = <String>{};
      final references = <String>{};
      void add(StringLiteral literal, {bool dependency = true}) {
        final uri = literal.stringValue;
        if (uri == null) throw StateError('Nonliteral URI in ${entry.key}');
        final target = resolve(entry.key, uri);
        references.add(target);
        if (dependency) dependencies.add(target);
      }

      for (final directive
          in parseString(content: entry.value).unit.directives) {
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
          add(directive.uri);
        } else if (directive is PartOfDirective && directive.uri != null) {
          add(directive.uri!, dependency: false);
        }
      }
      edges[entry.key] = dependencies;
      targets[entry.key] = references;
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
    const allowedSdk = {
      'dart:async',
      'dart:collection',
      'dart:convert',
      'dart:core',
      'dart:math',
      'dart:typed_data',
    };
    return [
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
