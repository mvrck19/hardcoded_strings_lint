import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

class HardcodedStringLintRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_hardcoded_strings_in_widgets',
    'Hardcoded string detected in widget ⚠️',
    correctionMessage:
        'Replace hardcoded string with a variable or localized string.',
  );

  HardcodedStringLintRule()
      : super(
          name: 'avoid_hardcoded_strings_in_widgets',
          description:
              'Identifies hardcoded strings passed to Flutter widget constructors.',
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this, context);
    registry.addSimpleStringLiteral(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final HardcodedStringLintRule rule;
  final RuleContext context;

  _Visitor(this.rule, this.context);

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    // Skip empty strings
    if (node.stringValue?.isEmpty ?? true) return;

    // Skip very short strings (single characters, operators, etc.)
    if (node.stringValue!.length <= 2) return;

    // Only check strings that are passed to widgets
    if (!_isPassedToWidget(node)) return;

    // Skip strings used as map keys
    if (_isMapKey(node)) return;

    // Skip strings in widget properties where hardcoding is acceptable
    if (_isAcceptableWidgetProperty(node)) return;

    // Skip strings that look like technical identifiers or configuration
    if (_isTechnicalString(node.stringValue!)) return;

    rule.reportAtNode(node);
  }

  bool _isMapKey(SimpleStringLiteral node) {
    final parent = node.parent;

    if (parent is IndexExpression) {
      return parent.index == node;
    }

    if (parent is MapLiteralEntry) {
      return parent.key == node;
    }

    return false;
  }

  bool _isPassedToWidget(SimpleStringLiteral node) {
    // We only consider strings that are direct arguments of a widget
    // constructor call. This avoids flagging strings located inside
    // callback/function bodies (e.g., logger.info('...') inside a
    // BlocListener listener).

    // Find the nearest ArgumentList ancestor that contains this string.
    final argumentList = node.thisOrAncestorOfType<ArgumentList>();
    if (argumentList == null) return false;

    // If there is a FunctionExpression/FunctionBody between the string
    // and the ArgumentList, then this string belongs to a different
    // invocation (e.g., a callback body) and should not be treated as
    // a widget argument.
    AstNode? walker = node.parent;
    while (walker != null && walker != argumentList) {
      if (walker is FunctionExpression || walker is FunctionBody) {
        return false;
      }
      walker = walker.parent;
    }

    // Ensure that this argument list belongs to an InstanceCreationExpression
    // (i.e., a constructor call) and that the constructed type is a Widget.
    final owner = argumentList.parent;
    if (owner is! InstanceCreationExpression) return false;

    final type = owner.staticType;
    if (type == null || !_isFlutterWidget(type.element)) return false;

    // Verify the string is directly part of this ArgumentList (either as a
    // positional argument or as the value of a NamedExpression).
    for (final arg in argumentList.arguments) {
      if (identical(arg, node)) return true;
      if (arg is NamedExpression && identical(arg.expression, node)) {
        return true;
      }
    }

    return false;
  }

  bool _isFlutterWidget(Element? element) {
    if (element == null) return false;

    if (element is ClassElement) {
      return _extendsWidget(element);
    }

    return false;
  }

  bool _extendsWidget(ClassElement element) {
    ClassElement? current = element;

    while (current != null) {
      final className = current.name;

      if (_isWidgetBaseClass(className ?? '')) {
        return true;
      }

      final supertype = current.supertype;
      if (supertype != null) {
        current = supertype.element is ClassElement
            ? supertype.element as ClassElement
            : null;
      } else {
        break;
      }
    }

    return false;
  }

  bool _isWidgetBaseClass(String className) {
    const widgetBaseClasses = {
      'Widget',
      'StatelessWidget',
      'StatefulWidget',
      'InheritedWidget',
      'RenderObjectWidget',
      'LeafRenderObjectWidget',
      'SingleChildRenderObjectWidget',
      'MultiChildRenderObjectWidget',
      'ProxyWidget',
      'ParentDataWidget',
      'InheritedTheme',
      'PreferredSizeWidget',
    };

    return widgetBaseClasses.contains(className);
  }

  bool _isAcceptableWidgetProperty(SimpleStringLiteral node) {
    final parent = node.parent;
    if (parent is! NamedExpression) return false;

    final propertyName = parent.name.label.name;

    const acceptableProperties = {
      // Accessibility and semantics
      'semanticsLabel',
      'excludeSemantics',

      // Technical identifiers
      'restorationId',
      'heroTag',
      'key',
      'debugLabel',

      // Asset and resource references
      'fontFamily',
      'package',
      'name',
      'asset',

      // Development and debugging
      'tooltip',

      // Widget-specific technical properties
      'textDirection',
      'locale',
      'materialType',
      'clipBehavior',
      'crossAxisAlignment',
      'mainAxisAlignment',
      'textAlign',
      'textBaseline',
      'overflow',
      'softWrap',
      'textScaleFactor',
    };

    return acceptableProperties.contains(propertyName);
  }

  bool _isTechnicalString(String value) {
    final technicalPatterns = [
      // URLs
      RegExp(r'^\w+://'),
      // Email addresses
      RegExp(r'^[\w\-\.]+@[\w\-\.]+\.\w+'),
      // Hex colors
      RegExp(r'^#[0-9A-Fa-f]{3,8}'),
      // Numbers with optional units
      RegExp(r'^\d+(\.\d+)?[a-zA-Z]*'),
      // CONSTANT_CASE (all caps with underscores, at least 2 parts)
      RegExp(r'^[A-Z][A-Z0-9]*_[A-Z0-9_]*'),
      // snake_case identifiers (lowercase with underscores, at least 2 parts)
      RegExp(r'^[a-z]+_[a-z_]+'),
      // File paths
      RegExp(r'^/[\w/\-\.]*'),
      // Dotted notation (e.g., package.asset)
      RegExp(r'^\w+\.\w+'),
      // File names with extensions
      RegExp(r'^[\w\-]+\.[\w]+'),
      // Identifiers with numbers/underscores/hyphens (but not pure words)
      RegExp(r'^[a-zA-Z0-9]*[_\-0-9]+[a-zA-Z0-9_\-]*'),
    ];

    return technicalPatterns.any((pattern) => pattern.hasMatch(value.trim()));
  }
}

