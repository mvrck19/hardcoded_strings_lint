import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:no_hardcoded_strings/src/fixes.dart';
import 'package:no_hardcoded_strings/src/hardcoded_strings_lint_base.dart';

final plugin = HardcodedStringsPlugin();

class HardcodedStringsPlugin extends Plugin {
  @override
  String get name => 'hardcoded_strings_lint';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(HardcodedStringLintRule());
    registry.registerFixForRule(
      HardcodedStringLintRule.code,
      AddIgnoreCommentFix.new,
    );
    registry.registerFixForRule(
      HardcodedStringLintRule.code,
      ExtractToVariableFix.new,
    );
  }
}
