
# Changelog

All notable changes to the no_hardcoded_strings package will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-04-02
### Fixed
- README install instructions: no `pubspec.yaml` entry needed — only `analysis_options.yaml` is required

## [1.0.0] - 2026-04-02

### Added
- Initial release of `no_hardcoded_strings` package (migrated and republished from `hardcoded_strings_lint`)
- Migrated from `custom_lint_builder` to the official `analysis_server_plugin` Dart SDK package — no more `custom_lint` dependency
- Lint rule `avoid_hardcoded_strings_in_widgets` to detect hardcoded strings in Flutter widgets
- Smart filtering system that ignores technical strings, map keys, and acceptable widget properties
- Built-in quick fixes:
  - Add ignore comment
  - Extract to variable (method and class scope)
- Intelligent detection of Flutter widget contexts
- Technical string pattern recognition (URLs, emails, hex colors, file paths, identifiers)
- Support for acceptable widget properties (semantics, debug labels, asset references, etc.)
- Automatic filtering of short strings (≤2 characters) and empty strings

### Technical Details
- Built on `analysis_server_plugin ^0.3.0`
- Requires Dart SDK `^3.10.0`
- Integrates with the Dart analysis server directly
