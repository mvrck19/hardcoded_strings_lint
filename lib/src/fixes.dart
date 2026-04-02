import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

class AddIgnoreCommentFix extends ResolvedCorrectionProducer {
  static const _kind = FixKind(
    'hardcoded_strings_lint.add_ignore',
    DartFixKindPriority.standard,
    'Add ignore comment',
  );

  AddIgnoreCommentFix({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final lineInfo = unitResult.lineInfo;
    final location = lineInfo.getLocation(node.offset);
    final lineStart = lineInfo.getOffsetOfLine(location.lineNumber - 1);

    final source = unitResult.content;
    final lineText = source.substring(lineStart, node.offset);
    final indentMatch = RegExp(r'^(\s*)').firstMatch(lineText);
    final indent = indentMatch?.group(1) ?? '';

    await builder.addDartFileEdit(file, (fileBuilder) {
      fileBuilder.addSimpleInsertion(
        lineStart,
        '$indent// ignore: hardcoded_strings_lint/avoid_hardcoded_strings_in_widgets\n',
      );
    });
  }
}

class ExtractToVariableFix extends ResolvedCorrectionProducer {
  static const _kind = FixKind(
    'hardcoded_strings_lint.extract_to_variable',
    DartFixKindPriority.standard - 10,
    'Extract to variable',
  );

  ExtractToVariableFix({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    if (node is! StringLiteral) return;
    final stringLiteral = node as StringLiteral;
    final stringValue = stringLiteral.stringValue;
    if (stringValue == null || stringValue.isEmpty) return;

    AstNode? parent = node.parent;
    while (parent != null &&
        parent is! MethodDeclaration &&
        parent is! ClassDeclaration) {
      parent = parent.parent;
    }

    if (parent == null) return;

    final variableName = _generateVariableName(stringValue);

    await builder.addDartFileEdit(file, (fileBuilder) {
      if (parent is MethodDeclaration) {
        final methodBody = parent.body;
        if (methodBody is BlockFunctionBody) {
          final block = methodBody.block;
          fileBuilder.addSimpleInsertion(
            block.leftBracket.offset + 1,
            '\n    const $variableName = ${node.toSource()};\n',
          );
          fileBuilder.addSimpleReplacement(
            SourceRange(node.offset, node.length),
            variableName,
          );
        }
      } else if (parent is ClassDeclaration) {
        fileBuilder.addSimpleInsertion(
          parent.leftBracket.offset + 1,
          '\n  static const $variableName = ${node.toSource()};\n',
        );
        fileBuilder.addSimpleReplacement(
          SourceRange(node.offset, node.length),
          variableName,
        );
      }
    });
  }

  String _generateVariableName(String value) {
    final words = value
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(3)
        .toList();

    if (words.isEmpty) return 'textValue';

    final camelCase = words.first +
        words
            .skip(1)
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join();

    return '${camelCase}Text';
  }
}
