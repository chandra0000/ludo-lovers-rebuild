import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element2.dart';
import 'package:analyzer/dart/element/type.dart';

/// Checks resolved member origins, not variable names or textual call patterns.
class CommandAuthorityVisitor extends RecursiveAstVisitor<void> {
  CommandAuthorityVisitor(this.source);
  final String source;
  final violations = <String>[];
  static const transitions = {'roll', 'movePawn', 'passTurn', 'execute'};
  static const engine = 'src/game/domain/ludo_game.dart';
  static const session = 'src/game/application/match_session.dart';
  static const presenter = 'src/features/match/match_turn_presenter.dart';
  static const factory = 'src/game/application/match_command_factory.dart';
  static const ai = 'src/game/domain/ai/seeded_ludo_ai.dart';

  bool _from(Element2? element, String path) =>
      element?.library2?.uri.toString().endsWith('/$path') ?? false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!transitions.contains(node.name) ||
        node.inDeclarationContext() ||
        node.thisOrAncestorOfType<CommentReference>() != null) {
      super.visitSimpleIdentifier(node);
      return;
    }
    final element = node.element;
    if (element is MethodElement2) {
      if (_from(element, engine) &&
          source != engine &&
          source != session &&
          source != ai) {
        violations.add(
          '$source:${node.offset} bypasses MatchSession with LudoGame.${node.name}',
        );
      }
      if (_from(element, session) &&
          node.name == 'execute' &&
          source != session &&
          source != presenter) {
        violations.add(
          '$source:${node.offset} bypasses presentation dispatch with MatchSession.execute',
        );
      }
    }
    final parent = node.parent;
    final receiver = switch (parent) {
      MethodInvocation p when identical(p.methodName, node) => p.realTarget,
      PropertyAccess p when identical(p.propertyName, node) => p.realTarget,
      PrefixedIdentifier p when identical(p.identifier, node) => p.prefix,
      _ => null,
    };
    if (receiver != null &&
        (receiver.staticType is DynamicType ||
            receiver.staticType is InvalidType ||
            element == null)) {
      violations
          .add('$source:${node.offset} untyped authority call ${node.name}');
    }
    super.visitSimpleIdentifier(node);
  }

  void _constructor(ConstructorName node) {
    final element = node.element;
    if (_from(element, session) &&
        {'RollDiceCommand', 'MovePawnCommand', 'PassTurnCommand'}
            .contains(element?.enclosingElement2.name3) &&
        source != factory) {
      violations.add(
        '$source:${node.offset} command construction must use MatchCommandFactory',
      );
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _constructor(node.constructorName);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitConstructorReference(ConstructorReference node) {
    _constructor(node.constructorName);
    super.visitConstructorReference(node);
  }
}
